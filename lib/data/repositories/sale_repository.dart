import 'dart:math';

import 'package:drift/drift.dart' hide Batch;
import 'package:intl/intl.dart';

import '../../core/constants/medicine_options.dart';
import '../../core/strings/app_strings.dart';
import '../../core/utils/stock_units.dart';
import '../local/app_database.dart';
import '../models/sale_models.dart';
import 'ledger_repository.dart';

class SaleRepository {
  SaleRepository(this._db) : _ledger = LedgerRepository(_db);

  final AppDatabase _db;
  final LedgerRepository _ledger;

  DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<Map<int, List<Batch>>> _fefoBatchMap(Iterable<int> medicineIds) async {
    final today = _today();
    final batches =
        await (_db.select(_db.batches)..where(
              (t) =>
                  t.medicineId.isIn(medicineIds) &
                  (t.quantity.isBiggerThanValue(0) |
                      t.looseQuantity.isBiggerThanValue(0)),
            ))
            .get();
    final grouped = <int, List<Batch>>{};
    for (final batch in batches) {
      final expiry = batch.expiryDate;
      if (expiry != null && expiry.isBefore(today)) continue;
      grouped.putIfAbsent(batch.medicineId, () => []).add(batch);
    }
    for (final list in grouped.values) {
      list.sort((a, b) {
        final left = a.expiryDate;
        final right = b.expiryDate;
        if (left == null && right == null) return a.id.compareTo(b.id);
        if (left == null) return 1;
        if (right == null) return -1;
        final byDate = left.compareTo(right);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    }
    return grouped;
  }

  Future<List<SellableMedicine>> searchSellable(String query) async {
    final pattern = '%${query.trim()}%';
    final medicines =
        await (_db.select(_db.medicines)
              ..where(
                (t) =>
                    t.name.like(pattern) |
                    t.genericName.like(pattern) |
                    t.company.like(pattern),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.name)])
              ..limit(30))
            .get();

    final byMedicine = await _fefoBatchMap(medicines.map((m) => m.id));
    final results = <SellableMedicine>[];
    for (final medicine in medicines) {
      final batches = byMedicine[medicine.id];
      if (batches == null || batches.isEmpty) continue;
      results.add(
        SellableMedicine(
          medicine: medicine,
          quantity: batches.fold(0, (sum, b) => sum + b.quantity),
          loose: batches.fold(0, (sum, b) => sum + b.looseQuantity),
          salePrice: batches.first.salePrice,
          expiry: batches.first.expiryDate,
        ),
      );
    }
    return results;
  }

  Future<String> _nextInvoice(DateTime date) async {
    final prefix = 'INV-${DateFormat('yyMMdd').format(date)}-';
    final latest =
        await (_db.select(_db.sales)
              ..where((t) => t.invoiceNumber.like('$prefix%'))
              ..orderBy([(t) => OrderingTerm.desc(t.id)])
              ..limit(1))
            .getSingleOrNull();
    final sequence = latest == null
        ? 0
        : int.tryParse(latest.invoiceNumber.substring(prefix.length)) ?? 0;
    return '$prefix${(sequence + 1).toString().padLeft(3, '0')}';
  }

  Future<String> save(SaleInput input) {
    return _db.transaction(() async {
      final subtotal = input.items.fold<int>(
        0,
        (sum, item) => sum + item.unitPrice * item.quantity,
      );
      final total = (subtotal - input.discount).clamp(0, subtotal);
      final partyId = input.partyId;
      final paid = partyId == null ? total : (input.paid ?? 0).clamp(0, total);
      final due = total - paid;
      final int? accountId = paid > 0
          ? input.accountId ?? await _ledger.cashAccountId()
          : null;

      final invoice = await _nextInvoice(input.soldAt);
      final saleId = await _db
          .into(_db.sales)
          .insert(
            SalesCompanion.insert(
              invoiceNumber: invoice,
              soldAt: input.soldAt,
              partyId: Value(partyId),
              subtotal: Value(subtotal),
              discount: Value(input.discount),
              totalAmount: Value(total),
              paidAmount: Value(paid),
            ),
          );

      final medicineIds = input.items.map((item) => item.medicineId).toSet();
      final medicines = {
        for (final medicine in await (_db.select(
          _db.medicines,
        )..where((t) => t.id.isIn(medicineIds))).get())
          medicine.id: medicine,
      };
      final batchMap = await _fefoBatchMap(medicineIds);

      for (final item in input.items) {
        final medicine = medicines[item.medicineId]!;
        final perUnit = medicine.piecesPerUnit;
        final asPieces =
            item.loose &&
            medicine.unit == MedicineOptions.strip &&
            perUnit != null;

        var need = item.quantity;
        final batches = batchMap[medicine.id] ?? const <Batch>[];
        for (var index = 0; index < batches.length && need > 0; index++) {
          final batch = batches[index];
          final int take;
          if (asPieces) {
            final pieces = batch.quantity * perUnit + batch.looseQuantity;
            take = min(pieces, need);
            final rest = StockUnits.deductLoose(
              quantity: batch.quantity,
              loose: batch.looseQuantity,
              perUnit: perUnit,
              sold: take,
            )!;
            await _updateStock(batch.id, rest.quantity, rest.loose);
            batches[index] = batch.copyWith(
              quantity: rest.quantity,
              looseQuantity: rest.loose,
            );
          } else {
            take = min(batch.quantity, need);
            if (take <= 0) continue;
            final remaining = batch.quantity - take;
            await _updateStock(batch.id, remaining, batch.looseQuantity);
            batches[index] = batch.copyWith(quantity: remaining);
          }
          need -= take;
          await _db
              .into(_db.saleItems)
              .insert(
                SaleItemsCompanion.insert(
                  saleId: saleId,
                  medicineId: medicine.id,
                  batchId: batch.id,
                  quantity: take,
                  salePrice: item.unitPrice,
                  isLoose: Value(asPieces),
                ),
              );
        }
        if (need > 0) throw InsufficientStockException(medicine.name);
      }

      if (partyId != null && due > 0) {
        await (_db.update(
          _db.parties,
        )..where((t) => t.id.equals(partyId))).write(
          PartiesCompanion.custom(
            dueAmount: _db.parties.dueAmount + Constant(due),
          ),
        );
      }

      if (partyId != null && paid > 0) {
        await _db
            .into(_db.payments)
            .insert(
              PaymentsCompanion.insert(
                partyId: partyId,
                saleId: Value(saleId),
                accountId: Value(accountId),
                direction: PaymentDirection.received,
                amount: paid,
                paidAt: input.soldAt,
              ),
            );
      }

      if (paid > 0) {
        await _ledger.addEntry(
          accountId: accountId!,
          amount: paid,
          direction: LedgerDirection.moneyIn,
          type: LedgerType.sale,
          occurredAt: input.soldAt,
          description: AppStrings.salePayment,
          reference: invoice,
        );
      }

      return invoice;
    });
  }

  Future<void> _updateStock(int batchId, int quantity, int loose) {
    return (_db.update(_db.batches)..where((t) => t.id.equals(batchId))).write(
      BatchesCompanion(quantity: Value(quantity), looseQuantity: Value(loose)),
    );
  }
}

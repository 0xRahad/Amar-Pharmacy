import 'dart:math';

import 'package:drift/drift.dart' hide Batch;
import 'package:intl/intl.dart';

import '../../core/constants/medicine_options.dart';
import '../../core/utils/stock_units.dart';
import '../local/app_database.dart';
import '../models/sale_models.dart';

class SaleRepository {
  SaleRepository(this._db);

  final AppDatabase _db;

  DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<List<Batch>> _fefoBatches(int medicineId) async {
    final today = _today();
    final batches =
        await (_db.select(_db.batches)..where(
              (t) =>
                  t.medicineId.equals(medicineId) &
                  (t.quantity.isBiggerThanValue(0) |
                      t.looseQuantity.isBiggerThanValue(0)),
            ))
            .get();
    final usable = batches
        .where((b) => b.expiryDate == null || !b.expiryDate!.isBefore(today))
        .toList();
    usable.sort((a, b) {
      final left = a.expiryDate;
      final right = b.expiryDate;
      if (left == null && right == null) return a.id.compareTo(b.id);
      if (left == null) return 1;
      if (right == null) return -1;
      final byDate = left.compareTo(right);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });
    return usable;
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

    final results = <SellableMedicine>[];
    for (final medicine in medicines) {
      final batches = await _fefoBatches(medicine.id);
      if (batches.isEmpty) continue;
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
    final stored =
        await (_db.select(_db.sales)
              ..where((t) => t.invoiceNumber.like('$prefix%')))
            .map((row) => row.invoiceNumber)
            .get();
    var highest = 0;
    for (final number in stored) {
      final sequence = int.tryParse(number.substring(prefix.length));
      if (sequence != null && sequence > highest) highest = sequence;
    }
    return '$prefix${(highest + 1).toString().padLeft(3, '0')}';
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

      for (final item in input.items) {
        final medicine = await (_db.select(
          _db.medicines,
        )..where((t) => t.id.equals(item.medicineId))).getSingle();
        final perUnit = medicine.piecesPerUnit;
        final asPieces =
            item.loose &&
            medicine.unit == MedicineOptions.strip &&
            perUnit != null;

        var need = item.quantity;
        for (final batch in await _fefoBatches(medicine.id)) {
          if (need == 0) break;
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
          } else {
            take = min(batch.quantity, need);
            if (take <= 0) continue;
            await _updateStock(
              batch.id,
              batch.quantity - take,
              batch.looseQuantity,
            );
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

      return invoice;
    });
  }

  Future<void> _updateStock(int batchId, int quantity, int loose) {
    return (_db.update(_db.batches)..where((t) => t.id.equals(batchId))).write(
      BatchesCompanion(quantity: Value(quantity), looseQuantity: Value(loose)),
    );
  }
}

import 'package:drift/drift.dart';

import '../../core/strings/app_strings.dart';
import '../local/app_database.dart';
import '../models/purchase_models.dart';
import 'ledger_repository.dart';
import 'medicine_repository.dart';

class PurchaseRepository {
  PurchaseRepository(this._db) : _ledger = LedgerRepository(_db);

  final AppDatabase _db;
  final LedgerRepository _ledger;

  Stream<List<PurchaseSummary>> watchAll() {
    final query =
        _db.select(_db.purchases).join([
          leftOuterJoin(
            _db.parties,
            _db.parties.id.equalsExp(_db.purchases.partyId),
          ),
        ])..orderBy([
          OrderingTerm.desc(_db.purchases.purchasedAt),
          OrderingTerm.desc(_db.purchases.id),
        ]);

    return query.watch().map(
      (rows) => [
        for (final row in rows)
          PurchaseSummary(
            purchase: row.readTable(_db.purchases),
            supplierName: row.readTableOrNull(_db.parties)?.name,
          ),
      ],
    );
  }

  Future<({int? purchasePrice, int? salePrice})> lastPrices(
    int medicineId,
  ) async {
    final item =
        await (_db.select(_db.purchaseItems)
              ..where((t) => t.medicineId.equals(medicineId))
              ..orderBy([(t) => OrderingTerm.desc(t.id)])
              ..limit(1))
            .getSingleOrNull();
    final batch =
        await (_db.select(_db.batches)
              ..where((t) => t.medicineId.equals(medicineId))
              ..orderBy([(t) => OrderingTerm.desc(t.id)])
              ..limit(1))
            .getSingleOrNull();
    return (
      purchasePrice: item?.purchasePrice ?? batch?.purchasePrice,
      salePrice: batch?.salePrice,
    );
  }

  Future<void> markPaid(int purchaseId, int accountId) {
    return _db.transaction(() async {
      final purchase = await (_db.select(
        _db.purchases,
      )..where((t) => t.id.equals(purchaseId))).getSingle();
      final due = purchase.totalAmount - purchase.paidAmount;
      if (due <= 0) return;

      await _ledger.addEntry(
        accountId: accountId,
        amount: due,
        direction: LedgerDirection.moneyOut,
        type: LedgerType.supplierPayment,
        occurredAt: DateTime.now(),
        description: AppStrings.supplierPayment,
        reference: purchase.invoiceNumber ?? '#$purchaseId',
      );

      await (_db.update(_db.purchases)..where((t) => t.id.equals(purchaseId)))
          .write(PurchasesCompanion(paidAmount: Value(purchase.totalAmount)));

      final partyId = purchase.partyId;
      if (partyId == null) return;

      await (_db.update(_db.parties)..where((t) => t.id.equals(partyId))).write(
        PartiesCompanion.custom(
          dueAmount: _db.parties.dueAmount - Constant(due),
        ),
      );
      await _db
          .into(_db.payments)
          .insert(
            PaymentsCompanion.insert(
              partyId: partyId,
              purchaseId: Value(purchaseId),
              accountId: Value(accountId),
              direction: PaymentDirection.paid,
              amount: due,
              paidAt: DateTime.now(),
            ),
          );
    });
  }

  Future<int> save(PurchaseInput input) {
    return _db.transaction(() async {
      final total = input.items.fold<int>(
        0,
        (sum, item) => sum + item.purchasePrice * item.quantity,
      );
      final paid = (input.paid ?? total).clamp(0, total);
      final due = total - paid;
      final int? accountId = paid > 0
          ? input.accountId ?? await _ledger.cashAccountId()
          : null;

      final purchaseId = await _db
          .into(_db.purchases)
          .insert(
            PurchasesCompanion.insert(
              purchasedAt: input.purchasedAt,
              partyId: Value(input.partyId),
              totalAmount: Value(total),
              paidAmount: Value(paid),
              dueDate: Value(input.dueDate),
              invoiceNumber: Value(input.invoiceNumber),
            ),
          );

      final medicines = MedicineRepository(_db);
      final reserved = input.items
          .map((item) => item.batchNumber.trim())
          .where((number) => number.isNotEmpty)
          .toList();

      for (final item in input.items) {
        var number = item.batchNumber.trim();
        if (number.isEmpty) {
          number = await medicines.nextBatchNumber(reserved: reserved);
          reserved.add(number);
        }

        final existing =
            await (_db.select(_db.batches)..where(
                  (t) =>
                      t.medicineId.equals(item.medicineId) &
                      t.batchNumber.equals(number),
                ))
                .getSingleOrNull();

        final int batchId;
        if (existing == null) {
          batchId = await _db
              .into(_db.batches)
              .insert(
                BatchesCompanion.insert(
                  medicineId: item.medicineId,
                  batchNumber: number,
                  expiryDate: Value(item.expiryDate),
                  purchasePrice: item.purchasePrice,
                  salePrice: item.salePrice,
                  quantity: Value(item.quantity),
                ),
              );
        } else {
          batchId = existing.id;
          await (_db.update(
            _db.batches,
          )..where((t) => t.id.equals(batchId))).write(
            BatchesCompanion(
              quantity: Value(existing.quantity + item.quantity),
              expiryDate: Value(existing.expiryDate ?? item.expiryDate),
            ),
          );
        }

        await _db
            .into(_db.purchaseItems)
            .insert(
              PurchaseItemsCompanion.insert(
                purchaseId: purchaseId,
                medicineId: item.medicineId,
                batchId: Value(batchId),
                quantity: item.quantity,
                purchasePrice: item.purchasePrice,
              ),
            );
      }

      final partyId = input.partyId;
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
                purchaseId: Value(purchaseId),
                accountId: Value(accountId),
                direction: PaymentDirection.paid,
                amount: paid,
                paidAt: input.purchasedAt,
              ),
            );
      }

      if (paid > 0) {
        await _ledger.addEntry(
          accountId: accountId!,
          amount: paid,
          direction: LedgerDirection.moneyOut,
          type: LedgerType.purchase,
          occurredAt: input.purchasedAt,
          description: AppStrings.purchasePayment,
          reference: input.invoiceNumber ?? '#$purchaseId',
        );
      }

      return purchaseId;
    });
  }
}

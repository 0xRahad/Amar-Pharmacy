import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

export 'tables.dart' show PartyType, PaymentDirection;

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Medicines,
    Batches,
    Parties,
    Purchases,
    PurchaseItems,
    Sales,
    SaleItems,
    Payments,
    OpeningDueAdjustments,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'amar_pharmacy'));

  static const int initialPaymentSchemaVersion = 8;

  @override
  int get schemaVersion => 9;

  Future<void> backfillInitialPayments() async {
    final saleRows =
        await (select(sales)..where(
              (t) => t.partyId.isNotNull() & t.paidAmount.isBiggerThanValue(0),
            ))
            .get();
    for (final sale in saleRows) {
      final recorded = payments.amount.sum();
      final row =
          await (selectOnly(payments)
                ..addColumns([recorded])
                ..where(payments.saleId.equals(sale.id)))
              .getSingle();
      final missing = sale.paidAmount - (row.read(recorded) ?? 0).toInt();
      if (missing <= 0) continue;
      await into(payments).insert(
        PaymentsCompanion.insert(
          partyId: sale.partyId!,
          saleId: Value(sale.id),
          direction: PaymentDirection.received,
          amount: missing,
          paidAt: sale.soldAt,
        ),
      );
    }

    final purchaseRows =
        await (select(purchases)..where(
              (t) => t.partyId.isNotNull() & t.paidAmount.isBiggerThanValue(0),
            ))
            .get();
    for (final purchase in purchaseRows) {
      final recorded = payments.amount.sum();
      final row =
          await (selectOnly(payments)
                ..addColumns([recorded])
                ..where(payments.purchaseId.equals(purchase.id)))
              .getSingle();
      final missing = purchase.paidAmount - (row.read(recorded) ?? 0).toInt();
      if (missing <= 0) continue;
      await into(payments).insert(
        PaymentsCompanion.insert(
          partyId: purchase.partyId!,
          purchaseId: Value(purchase.id),
          direction: PaymentDirection.paid,
          amount: missing,
          paidAt: purchase.purchasedAt,
        ),
      );
    }
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.alterTable(
          TableMigration(
            medicines,
            newColumns: [medicines.piecesPerUnit],
            columnTransformer: {
              medicines.piecesPerUnit: const CustomExpression<int>(
                "CASE WHEN unit = 'Strip' THEN pieces_per_strip ELSE NULL END",
              ),
              medicines.unit: const CustomExpression<String>(
                "CASE WHEN unit = 'Vial' THEN 'Vial/Ampoule' ELSE unit END",
              ),
            },
          ),
        );
        await migrator.addColumn(batches, batches.looseQuantity);
      }
      if (from < 3) {
        await migrator.alterTable(TableMigration(batches));
        await migrator.addColumn(parties, parties.dueAmount);
        await migrator.addColumn(purchases, purchases.paidAmount);
      }
      if (from < 4) {
        await migrator.addColumn(sales, sales.paidAmount);
        await migrator.addColumn(saleItems, saleItems.isLoose);
      }
      if (from < 5) {
        await migrator.createTable(appSettings);
      }
      if (from < 6) {
        await migrator.createIndex(batchesMedicineIdx);
        await migrator.createIndex(purchasesDateIdx);
        await migrator.createIndex(purchaseItemsPurchaseIdx);
        await migrator.createIndex(salesDateIdx);
        await migrator.createIndex(saleItemsSaleIdx);
      }
      if (from < 7) {
        await migrator.createIndex(partiesTypeIdx);
        await migrator.createIndex(partiesDueIdx);
        await migrator.createIndex(purchasesPartyIdx);
        await migrator.createIndex(salesPartyIdx);
        await migrator.createIndex(paymentsPartyIdx);
      }
      if (from < 8) {
        await migrator.addColumn(parties, parties.openingDue);
        await migrator.addColumn(parties, parties.contactName);
        await migrator.addColumn(parties, parties.contactPhone);
        await migrator.addColumn(purchases, purchases.dueDate);
        await backfillInitialPayments();
      }
      if (from < 9) {
        await migrator.createTable(openingDueAdjustments);
        await migrator.createIndex(openingDueAdjustmentsPartyIdx);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

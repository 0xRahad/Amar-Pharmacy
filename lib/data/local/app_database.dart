import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

export 'tables.dart'
    show
        PartyType,
        PaymentDirection,
        AccountKind,
        LedgerDirection,
        LedgerType,
        ExpenseStatus;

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
    Accounts,
    AccountOpeningAdjustments,
    LedgerEntries,
    ExpenseCategories,
    Expenses,
    Payments,
    OpeningDueAdjustments,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'amar_pharmacy'));

  static const int initialPaymentSchemaVersion = 8;
  static const int accountsSchemaVersion = 10;
  static const int accountsSafetySchemaVersion = 11;

  static const Map<AccountKind, String> defaultAccountNames = {
    AccountKind.cash: 'Cash',
    AccountKind.bkash: 'bKash',
    AccountKind.nagad: 'Nagad',
    AccountKind.bank: 'Bank',
  };

  static const List<String> defaultExpenseCategories = [
    'Shop rent',
    'Electricity bill',
    'Employee salary',
    'Transport',
    'Food and refreshments',
    'Internet and telephone',
    'Maintenance',
    'Other',
  ];

  @override
  int get schemaVersion => accountsSafetySchemaVersion;

  Future<void> initializeAccountsModule() async {
    final accountCount = accounts.id.count();
    final accountRow = await (selectOnly(
      accounts,
    )..addColumns([accountCount])).getSingle();
    if ((accountRow.read(accountCount) ?? 0) == 0) {
      await batch((batch) {
        batch.insertAll(accounts, [
          for (final kind in AccountKind.values)
            AccountsCompanion.insert(
              kind: kind,
              name: defaultAccountNames[kind]!,
            ),
        ]);
      });
    }

    final categoryCount = expenseCategories.id.count();
    final categoryRow = await (selectOnly(
      expenseCategories,
    )..addColumns([categoryCount])).getSingle();
    if ((categoryRow.read(categoryCount) ?? 0) == 0) {
      await batch((batch) {
        batch.insertAll(expenseCategories, [
          for (final name in defaultExpenseCategories)
            ExpenseCategoriesCompanion.insert(name: name),
        ]);
      });
    }
  }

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
    onCreate: (migrator) async {
      await migrator.createAll();
      await initializeAccountsModule();
    },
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
      if (from < accountsSchemaVersion) {
        await migrator.createTable(accounts);
        await migrator.createTable(ledgerEntries);
        await migrator.createTable(expenseCategories);
        await migrator.createTable(expenses);
        await migrator.addColumn(payments, payments.accountId);
        await migrator.createIndex(ledgerEntriesAccountIdx);
        await migrator.createIndex(ledgerEntriesDateIdx);
        await migrator.createIndex(ledgerEntriesTypeIdx);
        await migrator.createIndex(expensesDateIdx);
        await migrator.createIndex(expensesCategoryIdx);
        await migrator.createIndex(expensesAccountIdx);
        await initializeAccountsModule();
      }
      if (from < accountsSafetySchemaVersion) {
        if (from >= accountsSchemaVersion) {
          await migrator.addColumn(ledgerEntries, ledgerEntries.reversalOfId);
        }
        await migrator.createTable(accountOpeningAdjustments);
        await migrator.createIndex(accountOpeningAdjustmentsAccountIdx);
        await migrator.createIndex(ledgerEntriesReversalIdx);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

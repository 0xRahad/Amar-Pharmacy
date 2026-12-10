import 'dart:io';

import 'package:amar_pharmacy/data/local/app_database.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('schema 7 database upgrades to 11 without losing data', () async {
    final directory = Directory.systemTemp.createTempSync(
      'amar_pharmacy_migration_',
    );
    final file = File('${directory.path}/test.sqlite');

    AppDatabase? original;
    AppDatabase? migrated;

    addTearDown(() async {
      await migrated?.close();
      await original?.close();
      if (directory.existsSync()) {
        directory.deleteSync(recursive: true);
      }
    });

    final originalDb = AppDatabase(NativeDatabase(file));
    original = originalDb;
    await originalDb.customSelect('SELECT 1').get();

    final partyId = await originalDb
        .into(originalDb.parties)
        .insert(
          PartiesCompanion.insert(name: 'Rahim', type: PartyType.customer),
        );
    await originalDb
        .into(originalDb.sales)
        .insert(
          SalesCompanion.insert(
            invoiceNumber: 'INV-1',
            soldAt: DateTime(2026, 1, 1),
            partyId: Value(partyId),
            totalAmount: const Value(1000),
            paidAmount: const Value(400),
          ),
        );

    await originalDb.customStatement('DROP TABLE expenses');
    await originalDb.customStatement('DROP TABLE ledger_entries');
    await originalDb.customStatement('DROP TABLE expense_categories');
    await originalDb.customStatement(
      'ALTER TABLE payments DROP COLUMN account_id',
    );
    await originalDb.customStatement('DROP TABLE account_opening_adjustments');
    await originalDb.customStatement('DROP TABLE accounts');
    await originalDb.customStatement('DROP TABLE opening_due_adjustments');
    await originalDb.customStatement(
      'ALTER TABLE parties DROP COLUMN opening_due',
    );
    await originalDb.customStatement(
      'ALTER TABLE parties DROP COLUMN contact_name',
    );
    await originalDb.customStatement(
      'ALTER TABLE parties DROP COLUMN contact_phone',
    );
    await originalDb.customStatement(
      'ALTER TABLE purchases DROP COLUMN due_date',
    );
    await originalDb.customStatement('PRAGMA user_version = 7');
    await originalDb.close();
    original = null;

    final migratedDb = AppDatabase(NativeDatabase(file));
    migrated = migratedDb;
    await migratedDb.customSelect('SELECT 1').get();

    final party = await (migratedDb.select(
      migratedDb.parties,
    )..where((t) => t.id.equals(partyId))).getSingle();
    expect(party.name, 'Rahim');
    expect(party.dueAmount, 0);
    expect(party.openingDue, 0);

    final partyColumns = await migratedDb
        .customSelect('PRAGMA table_info(parties)')
        .get();
    expect(
      partyColumns.map((row) => row.read<String>('name')),
      containsAll(['opening_due', 'contact_name', 'contact_phone']),
    );

    final purchaseColumns = await migratedDb
        .customSelect('PRAGMA table_info(purchases)')
        .get();
    expect(
      purchaseColumns.map((row) => row.read<String>('name')),
      contains('due_date'),
    );

    final adjustments = await migratedDb
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'opening_due_adjustments'",
        )
        .get();
    expect(adjustments, isNotEmpty);

    final accounts = await migratedDb.select(migratedDb.accounts).get();
    expect(accounts.length, 4);
    expect(
      accounts.map((account) => account.kind).toSet(),
      AccountKind.values.toSet(),
    );

    final categories = await migratedDb
        .select(migratedDb.expenseCategories)
        .get();
    expect(categories.length, 8);

    final ledgerEntries = await migratedDb
        .select(migratedDb.ledgerEntries)
        .get();
    expect(ledgerEntries, isEmpty);
    final expenseRows = await migratedDb.select(migratedDb.expenses).get();
    expect(expenseRows, isEmpty);

    final openingAdjustments = await migratedDb
        .select(migratedDb.accountOpeningAdjustments)
        .get();
    expect(openingAdjustments, isEmpty);

    final ledgerColumns = await migratedDb
        .customSelect('PRAGMA table_info(ledger_entries)')
        .get();
    expect(
      ledgerColumns.map((row) => row.read<String>('name')),
      contains('reversal_of_id'),
    );

    final openingAdjustmentTable = await migratedDb
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'account_opening_adjustments'",
        )
        .get();
    expect(openingAdjustmentTable, isNotEmpty);

    final paymentColumns = await migratedDb
        .customSelect('PRAGMA table_info(payments)')
        .get();
    expect(
      paymentColumns.map((row) => row.read<String>('name')),
      contains('account_id'),
    );

    final payments = await migratedDb.select(migratedDb.payments).get();
    expect(payments.length, 1);
    expect(payments.single.amount, 400);
    expect(payments.single.saleId, isNotNull);
    expect(payments.single.accountId, isNull);

    await migratedDb.close();
    migrated = null;
  });

  test('schema 10 database upgrades to 11 and keeps ledger data', () async {
    final directory = Directory.systemTemp.createTempSync(
      'amar_pharmacy_migration_10_',
    );
    final file = File('${directory.path}/test.sqlite');

    AppDatabase? original;
    AppDatabase? migrated;

    addTearDown(() async {
      await migrated?.close();
      await original?.close();
      if (directory.existsSync()) {
        directory.deleteSync(recursive: true);
      }
    });

    final originalDb = AppDatabase(NativeDatabase(file));
    original = originalDb;
    await originalDb.customSelect('SELECT 1').get();

    final cash = await (originalDb.select(
      originalDb.accounts,
    )..where((t) => t.kind.equalsValue(AccountKind.cash))).getSingle();
    await (originalDb.update(originalDb.accounts)
          ..where((t) => t.id.equals(cash.id)))
        .write(const AccountsCompanion(openingBalance: Value(50000)));
    await originalDb
        .into(originalDb.ledgerEntries)
        .insert(
          LedgerEntriesCompanion.insert(
            accountId: cash.id,
            direction: LedgerDirection.moneyIn,
            amount: 1000,
            type: LedgerType.deposit,
            occurredAt: DateTime.now(),
            description: 'Owner deposit',
          ),
        );

    await originalDb.customStatement('DROP INDEX ledger_entries_reversal_idx');
    await originalDb.customStatement(
      'ALTER TABLE ledger_entries DROP COLUMN reversal_of_id',
    );
    await originalDb.customStatement('DROP TABLE account_opening_adjustments');
    await originalDb.customStatement('PRAGMA user_version = 10');
    await originalDb.close();
    original = null;

    final migratedDb = AppDatabase(NativeDatabase(file));
    migrated = migratedDb;
    await migratedDb.customSelect('SELECT 1').get();

    final ledger = await migratedDb
        .select(migratedDb.ledgerEntries)
        .getSingle();
    expect(ledger.amount, 1000);
    expect(ledger.description, 'Owner deposit');
    expect(ledger.reversalOfId, isNull);

    final ledgerColumns = await migratedDb
        .customSelect('PRAGMA table_info(ledger_entries)')
        .get();
    expect(
      ledgerColumns.map((row) => row.read<String>('name')),
      contains('reversal_of_id'),
    );

    final adjustments = await migratedDb
        .select(migratedDb.accountOpeningAdjustments)
        .get();
    expect(adjustments, isEmpty);

    final cashAfter = await (migratedDb.select(
      migratedDb.accounts,
    )..where((t) => t.id.equals(cash.id))).getSingle();
    expect(cashAfter.openingBalance, 50000);

    await migratedDb.close();
    migrated = null;
  });
}

import 'dart:io';

import 'package:amar_pharmacy/data/local/app_database.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('schema 7 database upgrades to 9 without losing data', () async {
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

    final payments = await migratedDb.select(migratedDb.payments).get();
    expect(payments.length, 1);
    expect(payments.single.amount, 400);
    expect(payments.single.saleId, isNotNull);

    await migratedDb.close();
    migrated = null;
  });
}

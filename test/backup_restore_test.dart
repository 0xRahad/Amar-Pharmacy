import 'package:amar_pharmacy/data/local/app_database.dart';
import 'package:amar_pharmacy/data/repositories/party_repository.dart';
import 'package:amar_pharmacy/data/repositories/sync_repository.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('current backups preserve adjustments, invoices and payments', () async {
    final source = AppDatabase(NativeDatabase.memory());
    final target = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      await source.close();
      await target.close();
    });

    final parties = PartyRepository(source);
    final customer = await parties.add(PartyType.customer, 'Rahim', '017');
    await parties.addOpeningDue(customer.id, 500);
    await parties.correctOpeningDue(customer.id, 300);

    final supplier = await parties.add(PartyType.supplier, 'Square', null);
    final purchaseId = await source
        .into(source.purchases)
        .insert(
          PurchasesCompanion.insert(
            purchasedAt: DateTime(2026, 1, 1),
            partyId: Value(supplier.id),
            invoiceNumber: const Value('SUP-1'),
            totalAmount: const Value(2000),
            paidAmount: const Value(500),
            dueDate: Value(DateTime(2026, 2, 1)),
          ),
        );
    await source
        .into(source.payments)
        .insert(
          PaymentsCompanion.insert(
            partyId: supplier.id,
            purchaseId: Value(purchaseId),
            direction: PaymentDirection.paid,
            amount: 500,
            paidAt: DateTime(2026, 1, 1),
          ),
        );
    await (source.update(source.parties)
          ..where((t) => t.id.equals(supplier.id)))
        .write(const PartiesCompanion(dueAmount: Value(1500)));

    final snapshot = await SyncRepository(source).snapshot();
    expect(snapshot['version'], source.schemaVersion);
    expect(snapshot['openingDueAdjustments'], hasLength(2));

    final result = await SyncRepository(target).restoreFrom(snapshot);
    expect(result, RestoreResult.restored);

    final restoredCustomer = await (target.select(
      target.parties,
    )..where((t) => t.id.equals(customer.id))).getSingle();
    expect(restoredCustomer.openingDue, 300);

    final adjustments = await target.select(target.openingDueAdjustments).get();
    expect(adjustments.length, 2);

    final restoredPurchase = await target.select(target.purchases).getSingle();
    expect(restoredPurchase.invoiceNumber, 'SUP-1');
    expect(restoredPurchase.dueDate, DateTime(2026, 2, 1));

    final restoredPayments = await target.select(target.payments).get();
    expect(restoredPayments.length, 1);
    expect(restoredPayments.single.amount, 500);
  });

  test('version 7 backups default new fields and backfill payments', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      await db.close();
    });

    final result = await SyncRepository(db).restoreFrom({
      'version': 7,
      'parties': [
        {
          'id': 1,
          'name': 'Old Customer',
          'phone': null,
          'address': null,
          'type': 0,
          'dueAmount': 100,
          'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch,
        },
        {
          'id': 2,
          'name': 'Old Supplier',
          'phone': null,
          'address': null,
          'type': 1,
          'dueAmount': 300,
          'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch,
        },
      ],
      'sales': [
        {
          'id': 1,
          'partyId': 1,
          'invoiceNumber': 'INV-1',
          'soldAt': DateTime(2026, 1, 1).millisecondsSinceEpoch,
          'subtotal': 1000,
          'discount': 0,
          'totalAmount': 1000,
          'paidAmount': 400,
          'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch,
        },
      ],
      'purchases': [
        {
          'id': 1,
          'partyId': 2,
          'invoiceNumber': null,
          'purchasedAt': DateTime(2026, 1, 1).millisecondsSinceEpoch,
          'totalAmount': 1000,
          'paidAmount': 300,
          'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch,
        },
      ],
    });

    expect(result, RestoreResult.restored);

    final parties = await db.select(db.parties).get();
    expect(parties.length, 2);
    expect(parties.every((party) => party.openingDue == 0), isTrue);
    expect(parties.every((party) => party.contactName == null), isTrue);
    expect(parties.every((party) => party.contactPhone == null), isTrue);

    final purchase = await db.select(db.purchases).getSingle();
    expect(purchase.dueDate, isNull);

    final payments = await db.select(db.payments).get();
    expect(payments.length, 2);
    expect(payments.map((payment) => payment.amount).toSet(), {400, 300});
  });

  test('backups from a newer schema are rejected', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      await db.close();
    });

    final result = await SyncRepository(db).restoreFrom({'version': 99});
    expect(result, RestoreResult.versionMismatch);
  });
}

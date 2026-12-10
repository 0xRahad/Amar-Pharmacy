import 'package:amar_pharmacy/data/local/app_database.dart';
import 'package:amar_pharmacy/data/models/account_models.dart';
import 'package:amar_pharmacy/data/repositories/accounts_repository.dart';
import 'package:amar_pharmacy/data/repositories/expense_repository.dart';
import 'package:amar_pharmacy/data/repositories/ledger_repository.dart';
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

    final accounts = AccountsRepository(source);
    final cash = (await accounts.accounts()).firstWhere(
      (account) => account.kind == AccountKind.cash,
    );
    await accounts.setOpeningBalances({cash.id: 10000});
    final now = DateTime.now();
    await accounts.deposit(accountId: cash.id, amount: 5000, occurredAt: now);
    final categories = await source.select(source.expenseCategories).get();
    await ExpenseRepository(source).addExpense(
      ExpenseInput(
        categoryId: categories.first.id,
        accountId: cash.id,
        amount: 1000,
        spentAt: now,
      ),
    );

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

    final restoredAccounts = await target.select(target.accounts).get();
    expect(restoredAccounts.length, 4);
    final restoredCategories = await target
        .select(target.expenseCategories)
        .get();
    expect(restoredCategories.length, 8);
    final restoredLedger = await target.select(target.ledgerEntries).get();
    expect(restoredLedger.length, 2);
    final restoredExpenses = await target.select(target.expenses).get();
    expect(restoredExpenses.length, 1);
    expect(restoredExpenses.single.amount, 1000);
    final restoredOpeningAdjustments = await target
        .select(target.accountOpeningAdjustments)
        .get();
    expect(restoredOpeningAdjustments.length, 1);
    expect(restoredOpeningAdjustments.single.previousAmount, 0);
    expect(restoredOpeningAdjustments.single.newAmount, 10000);
    expect(restoredOpeningAdjustments.single.delta, 10000);
    expect(await LedgerRepository(target).balance(cash.id), 14000);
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
    expect(payments.every((payment) => payment.accountId == null), isTrue);

    final accounts = await db.select(db.accounts).get();
    expect(accounts.length, 4);
    final categories = await db.select(db.expenseCategories).get();
    expect(categories.length, 8);
    expect(await db.select(db.ledgerEntries).get(), isEmpty);
    expect(await db.select(db.expenses).get(), isEmpty);
    expect(await db.select(db.accountOpeningAdjustments).get(), isEmpty);
  });

  test(
    'version 10 backups restore ledger entries without reversal links',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(() async {
        await db.close();
      });

      final result = await SyncRepository(db).restoreFrom({
        'version': 10,
        'accounts': [
          for (var index = 0; index < AccountKind.values.length; index++)
            {
              'id': index + 1,
              'kind': AccountKind.values[index].index,
              'name':
                  AppDatabase.defaultAccountNames[AccountKind.values[index]]!,
              'openingBalance': 0,
              'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch,
            },
        ],
        'ledgerEntries': [
          {
            'id': 1,
            'accountId': 1,
            'direction': LedgerDirection.moneyIn.index,
            'amount': 1000,
            'type': LedgerType.deposit.index,
            'occurredAt': DateTime(2026, 1, 1).millisecondsSinceEpoch,
            'description': 'Owner deposit',
            'reference': null,
            'transferGroup': null,
            'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch,
          },
        ],
      });

      expect(result, RestoreResult.restored);
      expect((await db.select(db.accounts).get()).length, 4);
      final ledger = await db.select(db.ledgerEntries).getSingle();
      expect(ledger.reversalOfId, isNull);
      expect(ledger.amount, 1000);
      expect((await db.select(db.expenseCategories).get()).length, 8);
      expect(await db.select(db.accountOpeningAdjustments).get(), isEmpty);
    },
  );

  test('backups from a newer schema are rejected', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      await db.close();
    });

    final result = await SyncRepository(db).restoreFrom({'version': 99});
    expect(result, RestoreResult.versionMismatch);
  });
}

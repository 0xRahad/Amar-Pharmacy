import 'package:amar_pharmacy/core/constants/medicine_options.dart';
import 'package:amar_pharmacy/data/local/app_database.dart';
import 'package:amar_pharmacy/data/models/account_models.dart';
import 'package:amar_pharmacy/data/models/medicine_models.dart';
import 'package:amar_pharmacy/data/models/party_models.dart';
import 'package:amar_pharmacy/data/models/purchase_models.dart';
import 'package:amar_pharmacy/data/models/sale_models.dart';
import 'package:amar_pharmacy/data/repositories/accounts_repository.dart';
import 'package:amar_pharmacy/data/repositories/expense_repository.dart';
import 'package:amar_pharmacy/data/repositories/ledger_repository.dart';
import 'package:amar_pharmacy/data/repositories/medicine_repository.dart';
import 'package:amar_pharmacy/data/repositories/party_repository.dart';
import 'package:amar_pharmacy/data/repositories/purchase_repository.dart';
import 'package:amar_pharmacy/data/repositories/report_repository.dart';
import 'package:amar_pharmacy/data/repositories/sale_repository.dart';
import 'package:amar_pharmacy/data/repositories/settings_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late AccountsRepository accounts;
  late LedgerRepository ledger;
  late MedicineRepository medicines;
  late SaleRepository sales;
  late PurchaseRepository purchases;
  late PartyRepository parties;
  late ExpenseRepository expenses;
  late Account cash;
  late Account bkash;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    accounts = AccountsRepository(db);
    ledger = LedgerRepository(db);
    medicines = MedicineRepository(db);
    sales = SaleRepository(db);
    purchases = PurchaseRepository(db);
    parties = PartyRepository(db);
    expenses = ExpenseRepository(db);
    final rows = await accounts.accounts();
    cash = rows.firstWhere((account) => account.kind == AccountKind.cash);
    bkash = rows.firstWhere((account) => account.kind == AccountKind.bkash);
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> addMedicine() {
    return medicines.save(
      MedicineInput(
        name: 'Napa',
        unit: MedicineOptions.strip,
        piecesPerUnit: 10,
        batches: [
          BatchInput(
            batchNumber: 'B1',
            expiryDate: DateTime(2030),
            purchasePrice: 1000,
            salePrice: 1500,
            quantity: 100,
          ),
        ],
      ),
    );
  }

  PurchaseInput purchaseInput({
    required int partyId,
    required int medicineId,
    int paid = 0,
  }) {
    return PurchaseInput(
      partyId: partyId,
      purchasedAt: DateTime.now(),
      paid: paid,
      items: [
        PurchaseItemInput(
          medicineId: medicineId,
          batchNumber: 'B2',
          expiryDate: DateTime(2030),
          purchasePrice: 1000,
          salePrice: 1400,
          quantity: 1,
        ),
      ],
    );
  }

  test('opening balances, deposits and withdrawals update balances', () async {
    await accounts.setOpeningBalances({cash.id: 100000});
    expect(await ledger.balance(cash.id), 100000);

    await accounts.deposit(
      accountId: cash.id,
      amount: 5000,
      occurredAt: DateTime.now(),
    );
    await accounts.withdraw(
      accountId: cash.id,
      amount: 3000,
      occurredAt: DateTime.now(),
    );
    expect(await ledger.balance(cash.id), 102000);

    final overview = await accounts.overview();
    expect(overview.totalBalance, 102000);
    expect(overview.todayReceived, 5000);
    expect(overview.todayPaid, 3000);
    expect(overview.todayExpenses, 0);

    await expectLater(
      accounts.withdraw(
        accountId: cash.id,
        amount: 999999,
        occurredAt: DateTime.now(),
      ),
      throwsA(isA<InsufficientBalanceException>()),
    );
  });

  test('transfers debit one account and credit another', () async {
    await accounts.setOpeningBalances({cash.id: 100000});
    await accounts.transferMoney(
      fromAccountId: cash.id,
      toAccountId: bkash.id,
      amount: 5000,
      occurredAt: DateTime.now(),
    );
    expect(await ledger.balance(cash.id), 95000);
    expect(await ledger.balance(bkash.id), 5000);

    final overview = await accounts.overview();
    expect(overview.todayReceived, 0);
    expect(overview.todayPaid, 0);

    final entries = await ledger.entries(const LedgerFilter());
    expect(entries.length, 2);
    expect(
      entries.every((row) => row.entry.type == LedgerType.transfer),
      isTrue,
    );

    await expectLater(
      accounts.transferMoney(
        fromAccountId: cash.id,
        toAccountId: bkash.id,
        amount: 200000,
        occurredAt: DateTime.now(),
      ),
      throwsA(isA<InsufficientBalanceException>()),
    );
    expect(
      () => accounts.transferMoney(
        fromAccountId: cash.id,
        toAccountId: cash.id,
        amount: 100,
        occurredAt: DateTime.now(),
      ),
      throwsA(isA<SameAccountTransferException>()),
    );
  });

  test('sale and purchase payments move the selected account', () async {
    final medicineId = await addMedicine();
    final customer = await parties.add(PartyType.customer, 'Rahim', null);
    final supplier = await parties.add(PartyType.supplier, 'Square', null);
    await accounts.setOpeningBalances({cash.id: 100000});

    await sales.save(
      SaleInput(
        soldAt: DateTime.now(),
        partyId: customer.id,
        paid: 1000,
        accountId: cash.id,
        items: [
          SaleItemInput(medicineId: medicineId, quantity: 1, unitPrice: 1000),
        ],
      ),
    );
    expect(await ledger.balance(cash.id), 101000);

    await purchases.save(
      purchaseInput(partyId: supplier.id, medicineId: medicineId, paid: 1000),
    );
    expect(await ledger.balance(cash.id), 100000);

    final entries = await ledger.entries(const LedgerFilter());
    expect(entries.length, 2);
    expect(entries.map((row) => row.entry.type).toSet(), {
      LedgerType.sale,
      LedgerType.purchase,
    });
  });

  test('purchase payments cannot exceed the account balance', () async {
    final medicineId = await addMedicine();
    final supplier = await parties.add(PartyType.supplier, 'Square', null);
    await accounts.setOpeningBalances({cash.id: 100});

    await expectLater(
      purchases.save(
        purchaseInput(partyId: supplier.id, medicineId: medicineId, paid: 1000),
      ),
      throwsA(isA<InsufficientBalanceException>()),
    );
    expect(await db.select(db.purchases).get(), isEmpty);
    expect(await ledger.balance(cash.id), 100);
  });

  test('customer collections and supplier payments update balances', () async {
    final medicineId = await addMedicine();
    final customer = await parties.add(PartyType.customer, 'Rahim', null);
    final supplier = await parties.add(PartyType.supplier, 'Square', null);
    await accounts.setOpeningBalances({cash.id: 100000});

    await sales.save(
      SaleInput(
        soldAt: DateTime.now(),
        partyId: customer.id,
        paid: 0,
        items: [
          SaleItemInput(medicineId: medicineId, quantity: 1, unitPrice: 1000),
        ],
      ),
    );
    await purchases.save(
      purchaseInput(partyId: supplier.id, medicineId: medicineId),
    );

    await parties.recordPayment(
      PartyPaymentInput(
        partyId: customer.id,
        amount: 500,
        paidAt: DateTime.now(),
        accountId: cash.id,
      ),
    );
    expect(await ledger.balance(cash.id), 100500);

    await parties.recordPayment(
      PartyPaymentInput(
        partyId: supplier.id,
        amount: 500,
        paidAt: DateTime.now(),
        accountId: cash.id,
      ),
    );
    expect(await ledger.balance(cash.id), 100000);

    final entries = await ledger.entries(const LedgerFilter());
    expect(entries.map((row) => row.entry.type).toSet(), {
      LedgerType.customerPayment,
      LedgerType.supplierPayment,
    });
  });

  test('supplier payments cannot exceed the account balance', () async {
    final medicineId = await addMedicine();
    final supplier = await parties.add(PartyType.supplier, 'Square', null);
    await accounts.setOpeningBalances({cash.id: 100});
    await purchases.save(
      purchaseInput(partyId: supplier.id, medicineId: medicineId),
    );

    await expectLater(
      parties.recordPayment(
        PartyPaymentInput(
          partyId: supplier.id,
          amount: 500,
          paidAt: DateTime.now(),
          accountId: cash.id,
        ),
      ),
      throwsA(isA<InsufficientBalanceException>()),
    );

    final detail = await parties.detail(supplier.id);
    expect(detail!.party.dueAmount, 1000);
    expect(detail.purchases.single.due, 1000);
    expect(await ledger.balance(cash.id), 100);
  });

  test('mark as paid records only one payment', () async {
    final medicineId = await addMedicine();
    final supplier = await parties.add(PartyType.supplier, 'Square', null);
    await accounts.setOpeningBalances({cash.id: 100000});
    final purchaseId = await purchases.save(
      purchaseInput(partyId: supplier.id, medicineId: medicineId),
    );

    await purchases.markPaid(purchaseId, cash.id);
    await purchases.markPaid(purchaseId, cash.id);

    expect(await ledger.balance(cash.id), 99000);
    final entries = await ledger.entries(const LedgerFilter());
    expect(
      entries
          .where((row) => row.entry.type == LedgerType.supplierPayment)
          .length,
      1,
    );
    expect((await db.select(db.payments).get()).length, 1);
    final purchase = await (db.select(
      db.purchases,
    )..where((t) => t.id.equals(purchaseId))).getSingle();
    expect(purchase.paidAmount, 1000);
  });

  test('expenses and owner movements do not change gross profit', () async {
    final medicineId = await addMedicine();
    await accounts.setOpeningBalances({cash.id: 10000});
    final soldAt = DateTime.now();

    await sales.save(
      SaleInput(
        soldAt: soldAt,
        paid: 1500,
        accountId: cash.id,
        items: [
          SaleItemInput(medicineId: medicineId, quantity: 1, unitPrice: 1500),
        ],
      ),
    );
    final categories = await db.select(db.expenseCategories).get();
    await expenses.addExpense(
      ExpenseInput(
        categoryId: categories.first.id,
        accountId: cash.id,
        amount: 200,
        spentAt: soldAt,
      ),
    );

    final report = ReportRepository(db, SettingsRepository(db));
    final totals = await report.salesTotals(
      soldAt,
      soldAt.add(const Duration(days: 1)),
    );
    expect(totals.sales, 1500);
    expect(totals.profit, 500);

    final expenseRows = await db.select(db.expenses).get();
    final totalExpenses = expenseRows.fold<int>(
      0,
      (sum, expense) => sum + expense.amount,
    );
    expect(totals.profit - totalExpenses, 300);

    await accounts.deposit(accountId: cash.id, amount: 500, occurredAt: soldAt);
    final totalsAfter = await report.salesTotals(
      soldAt,
      soldAt.add(const Duration(days: 1)),
    );
    expect(totalsAfter.profit, 500);
  });

  test(
    'opening balance corrections are audited and invalid corrections rejected',
    () async {
      await accounts.setOpeningBalances({cash.id: 100000});
      var audit = await db.select(db.accountOpeningAdjustments).get();
      expect(audit.length, 1);
      expect(audit.single.previousAmount, 0);
      expect(audit.single.newAmount, 100000);
      expect(audit.single.delta, 100000);

      await accounts.setOpeningBalances({cash.id: 120000});
      audit = await db.select(db.accountOpeningAdjustments).get();
      audit.sort((left, right) => left.id.compareTo(right.id));
      expect(audit.length, 2);
      expect(audit.last.previousAmount, 100000);
      expect(audit.last.newAmount, 120000);
      expect(audit.last.delta, 20000);
      expect(await ledger.balance(cash.id), 120000);

      await accounts.withdraw(
        accountId: cash.id,
        amount: 120000,
        occurredAt: DateTime.now(),
      );
      expect(await ledger.balance(cash.id), 0);

      await expectLater(
        accounts.setOpeningBalances({cash.id: 50000}),
        throwsA(isA<OpeningBalanceTooLowException>()),
      );
      final unchanged = await (db.select(
        db.accounts,
      )..where((t) => t.id.equals(cash.id))).getSingle();
      expect(unchanged.openingBalance, 120000);
      expect((await db.select(db.accountOpeningAdjustments).get()).length, 2);
    },
  );

  test('transactions before the accounting start date are rejected', () async {
    await accounts.setOpeningBalances({cash.id: 100000});
    await expectLater(
      accounts.deposit(
        accountId: cash.id,
        amount: 1000,
        occurredAt: DateTime(2000, 1, 1),
      ),
      throwsA(isA<TransactionBeforeStartException>()),
    );
    expect(await ledger.balance(cash.id), 100000);
    expect(await db.select(db.ledgerEntries).get(), isEmpty);
  });

  test(
    'ledger search matches Bengali and English descriptions and accounts',
    () async {
      final medicineId = await addMedicine();
      await accounts.setOpeningBalances({cash.id: 100000});
      await sales.save(
        SaleInput(
          soldAt: DateTime.now(),
          paid: 1500,
          accountId: cash.id,
          items: [
            SaleItemInput(medicineId: medicineId, quantity: 1, unitPrice: 1500),
          ],
        ),
      );

      final english = await ledger.entries(
        const LedgerFilter(search: 'Sale payment'),
      );
      final bengali = await ledger.entries(
        const LedgerFilter(search: 'বিক্রয়'),
      );
      final account = await ledger.entries(const LedgerFilter(search: 'ক্যাশ'));
      final reference = await ledger.entries(
        const LedgerFilter(search: 'INV-'),
      );
      expect(english.length, 1);
      expect(bengali.length, 1);
      expect(account.length, 1);
      expect(reference.length, 1);
    },
  );

  test('owner entries can be reversed without deleting history', () async {
    await accounts.setOpeningBalances({cash.id: 100000});
    await accounts.deposit(
      accountId: cash.id,
      amount: 1000,
      occurredAt: DateTime.now(),
    );
    var deposits = await ledger.entries(
      const LedgerFilter(type: LedgerType.deposit),
    );
    expect(deposits.length, 1);
    await accounts.cancelLedgerTransaction(deposits.single.entry);
    expect(await ledger.balance(cash.id), 100000);

    deposits = await ledger.entries(
      const LedgerFilter(type: LedgerType.deposit),
    );
    expect(deposits.length, 2);
    expect(deposits.where((row) => row.reversed).length, 1);
    expect(deposits.where((row) => row.entry.reversalOfId != null).length, 1);
    await expectLater(
      accounts.cancelLedgerTransaction(
        deposits.firstWhere((row) => row.reversed).entry,
      ),
      throwsA(isA<AlreadyReversedException>()),
    );

    await accounts.withdraw(
      accountId: cash.id,
      amount: 500,
      occurredAt: DateTime.now(),
    );
    var withdrawals = await ledger.entries(
      const LedgerFilter(type: LedgerType.withdrawal),
    );
    await accounts.cancelLedgerTransaction(withdrawals.single.entry);
    expect(await ledger.balance(cash.id), 100000);
    withdrawals = await ledger.entries(
      const LedgerFilter(type: LedgerType.withdrawal),
    );
    expect(withdrawals.length, 2);
    expect(withdrawals.where((row) => row.reversed).length, 1);
  });

  test('deposit reversal cannot create a negative balance', () async {
    await accounts.setOpeningBalances({cash.id: 1000});
    await accounts.deposit(
      accountId: cash.id,
      amount: 500,
      occurredAt: DateTime.now(),
    );
    await accounts.withdraw(
      accountId: cash.id,
      amount: 1500,
      occurredAt: DateTime.now(),
    );
    final deposit = (await ledger.entries(
      const LedgerFilter(type: LedgerType.deposit),
    )).single;

    await expectLater(
      accounts.cancelLedgerTransaction(deposit.entry),
      throwsA(isA<InsufficientBalanceException>()),
    );
    expect(await ledger.balance(cash.id), 0);
    expect(
      await ledger.entries(const LedgerFilter(type: LedgerType.deposit)),
      hasLength(1),
    );
  });

  test(
    'transfers can be cancelled atomically and prevent invalid balances',
    () async {
      await accounts.setOpeningBalances({cash.id: 100000});
      await accounts.transferMoney(
        fromAccountId: cash.id,
        toAccountId: bkash.id,
        amount: 5000,
        occurredAt: DateTime.now(),
      );
      var transfers = await ledger.entries(
        const LedgerFilter(type: LedgerType.transfer),
      );
      expect(transfers.length, 2);
      final original = transfers.firstWhere(
        (row) => row.entry.reversalOfId == null,
      );
      await accounts.cancelLedgerTransaction(original.entry);
      expect(await ledger.balance(cash.id), 100000);
      expect(await ledger.balance(bkash.id), 0);

      transfers = await ledger.entries(
        const LedgerFilter(type: LedgerType.transfer),
      );
      expect(transfers.length, 4);
      expect(transfers.where((row) => row.reversed).length, 2);
      await expectLater(
        accounts.cancelLedgerTransaction(original.entry),
        throwsA(isA<AlreadyReversedException>()),
      );

      await accounts.transferMoney(
        fromAccountId: cash.id,
        toAccountId: bkash.id,
        amount: 1000,
        occurredAt: DateTime.now(),
      );
      await accounts.withdraw(
        accountId: bkash.id,
        amount: 800,
        occurredAt: DateTime.now(),
      );
      final second =
          (await ledger.entries(const LedgerFilter(type: LedgerType.transfer)))
              .firstWhere(
                (row) =>
                    row.entry.reversalOfId == null &&
                    row.entry.transferGroup != null &&
                    !row.reversed,
              );
      await expectLater(
        accounts.cancelLedgerTransaction(second.entry),
        throwsA(isA<InsufficientBalanceException>()),
      );
      expect(await ledger.balance(cash.id), 99000);
      expect(await ledger.balance(bkash.id), 200);
    },
  );
}

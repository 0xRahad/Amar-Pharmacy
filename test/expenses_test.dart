import 'package:amar_pharmacy/data/local/app_database.dart';
import 'package:amar_pharmacy/data/models/account_models.dart';
import 'package:amar_pharmacy/data/repositories/accounts_repository.dart';
import 'package:amar_pharmacy/data/repositories/expense_repository.dart';
import 'package:amar_pharmacy/data/repositories/ledger_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late AccountsRepository accounts;
  late ExpenseRepository expenses;
  late LedgerRepository ledger;
  late Account cash;
  late ExpenseCategory category;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    accounts = AccountsRepository(db);
    expenses = ExpenseRepository(db);
    ledger = LedgerRepository(db);
    cash = (await accounts.accounts()).firstWhere(
      (account) => account.kind == AccountKind.cash,
    );
    final categories = await expenses.watchCategories().first;
    category = categories.first;
    await accounts.setOpeningBalances({cash.id: 10000});
  });

  tearDown(() async {
    await db.close();
  });

  ExpenseInput input(int amount) {
    return ExpenseInput(
      categoryId: category.id,
      accountId: cash.id,
      amount: amount,
      spentAt: DateTime.now(),
    );
  }

  test('default expense categories are seeded', () async {
    final categories = await expenses.watchCategories().first;
    expect(categories.length, 8);
    expect(
      categories.map((item) => item.name),
      containsAll(AppDatabase.defaultExpenseCategories),
    );
  });

  test('expense cancellation reverses the account movement', () async {
    final id = await expenses.addExpense(input(1000));
    expect(await ledger.balance(cash.id), 9000);

    var rows = await expenses.expenses(const ExpenseFilter());
    expect(rows.single.expense.status, ExpenseStatus.active);
    var overview = await accounts.overview();
    expect(overview.todayExpenses, 1000);
    expect(overview.todayPaid, 1000);

    await expenses.cancelExpense(id);
    expect(await ledger.balance(cash.id), 10000);

    overview = await accounts.overview();
    expect(overview.todayExpenses, 0);

    rows = await expenses.expenses(const ExpenseFilter());
    expect(rows.single.expense.status, ExpenseStatus.cancelled);
    expect(rows.single.expense.cancelledAt, isNotNull);

    final entries = await ledger.entries(const LedgerFilter());
    expect(entries.length, 2);
  });

  test(
    'expense correction cancels the old row and records the new one',
    () async {
      final id = await expenses.addExpense(input(1000));
      final newId = await expenses.correctExpense(id, input(600));

      expect(await ledger.balance(cash.id), 9400);

      final rows = await expenses.expenses(const ExpenseFilter());
      expect(rows.length, 2);
      final active = rows
          .where((row) => row.expense.status == ExpenseStatus.active)
          .single;
      final cancelled = rows
          .where((row) => row.expense.status == ExpenseStatus.cancelled)
          .single;
      expect(active.expense.id, newId);
      expect(active.expense.amount, 600);
      expect(cancelled.expense.id, id);

      final entries = await ledger.entries(const LedgerFilter());
      expect(entries.length, 3);
    },
  );

  test('expense cannot exceed the account balance', () async {
    await accounts.setOpeningBalances({cash.id: 100});
    await expectLater(
      expenses.addExpense(input(500)),
      throwsA(isA<InsufficientBalanceException>()),
    );
    expect(await db.select(db.expenses).get(), isEmpty);
    expect(await ledger.balance(cash.id), 100);
  });

  test('custom categories are stored and reusable', () async {
    final id = await expenses.addCategory('Packaging');
    final categories = await expenses.watchCategories().first;
    expect(
      categories.any((item) => item.id == id && item.name == 'Packaging'),
      isTrue,
    );

    final expenseId = await expenses.addExpense(
      ExpenseInput(
        categoryId: id,
        accountId: cash.id,
        amount: 100,
        spentAt: DateTime.now(),
      ),
    );
    final rows = await expenses.expenses(const ExpenseFilter());
    final record = rows.firstWhere((row) => row.expense.id == expenseId);
    expect(record.category.name, 'Packaging');
    expect(await ledger.balance(cash.id), 9900);
  });
}

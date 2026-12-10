import 'package:drift/drift.dart';

import '../../core/strings/app_strings.dart';
import '../local/app_database.dart';
import '../models/account_models.dart';
import 'ledger_repository.dart';

class ExpenseRepository {
  ExpenseRepository(this._db) : _ledger = LedgerRepository(_db);

  final AppDatabase _db;
  final LedgerRepository _ledger;

  Stream<List<ExpenseCategory>> watchCategories() {
    return (_db.select(
      _db.expenseCategories,
    )..orderBy([(t) => OrderingTerm.asc(t.name)])).watch();
  }

  Future<int> addCategory(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw const InvalidExpenseException();
    final existing = await (_db.select(
      _db.expenseCategories,
    )..where((t) => t.name.equals(trimmed))).getSingleOrNull();
    if (existing != null) return existing.id;
    return _db
        .into(_db.expenseCategories)
        .insert(ExpenseCategoriesCompanion.insert(name: trimmed));
  }

  Future<List<ExpenseRecord>> expenses(ExpenseFilter filter) async {
    final query =
        _db.select(_db.expenses).join([
          innerJoin(
            _db.expenseCategories,
            _db.expenseCategories.id.equalsExp(_db.expenses.categoryId),
          ),
          innerJoin(
            _db.accounts,
            _db.accounts.id.equalsExp(_db.expenses.accountId),
          ),
        ])..orderBy([
          OrderingTerm.desc(_db.expenses.spentAt),
          OrderingTerm.desc(_db.expenses.id),
        ]);

    Expression<bool>? condition;
    if (filter.categoryId != null) {
      condition = _db.expenses.categoryId.equals(filter.categoryId!);
    }
    if (filter.from != null) {
      final next = _db.expenses.spentAt.isBiggerOrEqualValue(filter.from!);
      condition = condition == null ? next : condition & next;
    }
    if (filter.to != null) {
      final next = _db.expenses.spentAt.isSmallerThanValue(filter.to!);
      condition = condition == null ? next : condition & next;
    }
    if (condition != null) query.where(condition);

    return [
      for (final row in await query.get())
        ExpenseRecord(
          expense: row.readTable(_db.expenses),
          category: row.readTable(_db.expenseCategories),
          account: row.readTable(_db.accounts),
        ),
    ];
  }

  Stream<List<ExpenseRecord>> watchExpenses(ExpenseFilter filter) async* {
    yield await expenses(filter);
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([
        _db.expenses,
        _db.expenseCategories,
        _db.accounts,
      ]),
    )) {
      yield await expenses(filter);
    }
  }

  Future<int> addExpense(ExpenseInput input) {
    return _db.transaction(() async {
      if (input.amount <= 0) throw const InvalidAmountException();
      final category = await (_db.select(
        _db.expenseCategories,
      )..where((t) => t.id.equals(input.categoryId))).getSingleOrNull();
      if (category == null) throw const InvalidExpenseException();
      final account = await _ledger.requireAccount(input.accountId);

      final id = await _db
          .into(_db.expenses)
          .insert(
            ExpensesCompanion.insert(
              categoryId: category.id,
              accountId: account.id,
              amount: input.amount,
              spentAt: input.spentAt,
              note: Value(input.note),
              status: Value(ExpenseStatus.active),
            ),
          );
      await _ledger.addEntry(
        accountId: account.id,
        amount: input.amount,
        direction: LedgerDirection.moneyOut,
        type: LedgerType.expense,
        occurredAt: input.spentAt,
        description: category.name,
        reference: '#$id',
      );
      return id;
    });
  }

  Future<int> correctExpense(int expenseId, ExpenseInput input) {
    return _db.transaction(() async {
      if (input.amount <= 0) throw const InvalidAmountException();
      final old = await (_db.select(
        _db.expenses,
      )..where((t) => t.id.equals(expenseId))).getSingleOrNull();
      if (old == null || old.status == ExpenseStatus.cancelled) {
        throw const InvalidExpenseException();
      }
      final category = await (_db.select(
        _db.expenseCategories,
      )..where((t) => t.id.equals(input.categoryId))).getSingleOrNull();
      if (category == null) throw const InvalidExpenseException();
      final account = await _ledger.requireAccount(input.accountId);

      await (_db.update(
        _db.expenses,
      )..where((t) => t.id.equals(expenseId))).write(
        ExpensesCompanion(
          status: Value(ExpenseStatus.cancelled),
          cancelledAt: Value(DateTime.now()),
        ),
      );
      await _ledger.addEntry(
        accountId: old.accountId,
        amount: old.amount,
        direction: LedgerDirection.moneyIn,
        type: LedgerType.expense,
        occurredAt: DateTime.now(),
        description: AppStrings.expenseCancelled,
        reference: '#$expenseId',
      );

      final newId = await _db
          .into(_db.expenses)
          .insert(
            ExpensesCompanion.insert(
              categoryId: category.id,
              accountId: account.id,
              amount: input.amount,
              spentAt: input.spentAt,
              note: Value(input.note),
              status: Value(ExpenseStatus.active),
            ),
          );
      await _ledger.addEntry(
        accountId: account.id,
        amount: input.amount,
        direction: LedgerDirection.moneyOut,
        type: LedgerType.expense,
        occurredAt: input.spentAt,
        description: category.name,
        reference: '#$newId',
      );
      return newId;
    });
  }

  Future<void> cancelExpense(int expenseId) {
    return _db.transaction(() async {
      final expense = await (_db.select(
        _db.expenses,
      )..where((t) => t.id.equals(expenseId))).getSingleOrNull();
      if (expense == null || expense.status == ExpenseStatus.cancelled) {
        throw const InvalidExpenseException();
      }
      await (_db.update(
        _db.expenses,
      )..where((t) => t.id.equals(expenseId))).write(
        ExpensesCompanion(
          status: Value(ExpenseStatus.cancelled),
          cancelledAt: Value(DateTime.now()),
        ),
      );
      await _ledger.addEntry(
        accountId: expense.accountId,
        amount: expense.amount,
        direction: LedgerDirection.moneyIn,
        type: LedgerType.expense,
        occurredAt: DateTime.now(),
        description: AppStrings.expenseCancelled,
        reference: '#$expenseId',
      );
    });
  }
}

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/strings/app_strings.dart';
import '../local/app_database.dart';
import '../models/account_models.dart';
import 'ledger_repository.dart';

class AccountsRepository {
  AccountsRepository(this._db) : _ledger = LedgerRepository(_db);

  final AppDatabase _db;
  final LedgerRepository _ledger;

  Stream<List<Account>> watchAccounts() {
    return (_db.select(
      _db.accounts,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).watch();
  }

  Future<List<Account>> accounts() {
    return (_db.select(
      _db.accounts,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  }

  Future<AccountsOverview> overview() async {
    final accountRows = await accounts();
    final balances = <AccountBalance>[];
    for (final account in accountRows) {
      balances.add(
        AccountBalance(
          account: account,
          balance: await _ledger.balance(account.id),
        ),
      );
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final todayEntries = await _ledger.entries(
      LedgerFilter(from: today, to: tomorrow),
    );

    var received = 0;
    var paid = 0;
    for (final row in todayEntries) {
      if (row.entry.type == LedgerType.transfer) continue;
      if (row.entry.direction == LedgerDirection.moneyIn) {
        received += row.entry.amount;
      } else {
        paid += row.entry.amount;
      }
    }

    final expenseTotal = _db.expenses.amount.sum();
    final expenseRow =
        await (_db.selectOnly(_db.expenses)
              ..addColumns([expenseTotal])
              ..where(
                _db.expenses.status.equalsValue(ExpenseStatus.active) &
                    _db.expenses.spentAt.isBiggerOrEqualValue(today) &
                    _db.expenses.spentAt.isSmallerThanValue(tomorrow),
              ))
            .getSingle();

    final earliestAccount = accountRows.isEmpty
        ? now
        : accountRows
              .map((account) => account.createdAt)
              .reduce((left, right) => left.isBefore(right) ? left : right);
    var startedAt = DateTime(
      earliestAccount.year,
      earliestAccount.month,
      earliestAccount.day,
    );
    final firstEntry =
        await (_db.select(_db.ledgerEntries)
              ..orderBy([(t) => OrderingTerm.asc(t.occurredAt)])
              ..limit(1))
            .getSingleOrNull();
    if (firstEntry != null) {
      final entryDate = DateTime(
        firstEntry.occurredAt.year,
        firstEntry.occurredAt.month,
        firstEntry.occurredAt.day,
      );
      if (entryDate.isBefore(startedAt)) startedAt = entryDate;
    }

    return AccountsOverview(
      balances: balances,
      totalBalance: balances.fold<int>(0, (sum, item) => sum + item.balance),
      todayReceived: received,
      todayPaid: paid,
      todayExpenses: (expenseRow.read(expenseTotal) ?? 0).toInt(),
      startedAt: startedAt,
    );
  }

  Stream<AccountsOverview> watchOverview() async* {
    yield await overview();
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([
        _db.accounts,
        _db.ledgerEntries,
        _db.expenses,
      ]),
    )) {
      yield await overview();
    }
  }

  Stream<int> watchBalance(int accountId) async* {
    yield await _ledger.balance(accountId);
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([_db.accounts, _db.ledgerEntries]),
    )) {
      yield await _ledger.balance(accountId);
    }
  }

  Future<void> setOpeningBalances(Map<int, int> balances) {
    return _db.transaction(() async {
      final changes = <int, ({int previous, int next})>{};
      for (final entry in balances.entries) {
        if (entry.value < 0) throw const InvalidAmountException();
        final account = await _ledger.requireAccount(entry.key);
        if (entry.value == account.openingBalance) continue;
        final current = await _ledger.balance(entry.key);
        final net = current - account.openingBalance;
        if (entry.value + net < 0) {
          throw OpeningBalanceTooLowException(account.name);
        }
        changes[entry.key] = (
          previous: account.openingBalance,
          next: entry.value,
        );
      }
      for (final entry in changes.entries) {
        final previous = entry.value.previous;
        final next = entry.value.next;
        await (_db.update(_db.accounts)..where((t) => t.id.equals(entry.key)))
            .write(AccountsCompanion(openingBalance: Value(next)));
        await _db
            .into(_db.accountOpeningAdjustments)
            .insert(
              AccountOpeningAdjustmentsCompanion.insert(
                accountId: entry.key,
                previousAmount: previous,
                newAmount: next,
                delta: next - previous,
                adjustedAt: DateTime.now(),
              ),
            );
      }
    });
  }

  Future<void> deposit({
    required int accountId,
    required int amount,
    required DateTime occurredAt,
    String? note,
  }) {
    return _db.transaction(() async {
      await _ledger.addEntry(
        accountId: accountId,
        amount: amount,
        direction: LedgerDirection.moneyIn,
        type: LedgerType.deposit,
        occurredAt: occurredAt,
        description: _description(note, AppStrings.ownerDeposit),
      );
    });
  }

  Future<void> withdraw({
    required int accountId,
    required int amount,
    required DateTime occurredAt,
    String? note,
  }) {
    return _db.transaction(() async {
      await _ledger.addEntry(
        accountId: accountId,
        amount: amount,
        direction: LedgerDirection.moneyOut,
        type: LedgerType.withdrawal,
        occurredAt: occurredAt,
        description: _description(note, AppStrings.ownerWithdrawal),
      );
    });
  }

  Future<void> transferMoney({
    required int fromAccountId,
    required int toAccountId,
    required int amount,
    required DateTime occurredAt,
    String? note,
  }) {
    if (fromAccountId == toAccountId) {
      throw const SameAccountTransferException();
    }
    return _db.transaction(() async {
      final from = await _ledger.requireAccount(fromAccountId);
      final to = await _ledger.requireAccount(toAccountId);
      final group = const Uuid().v4();
      final description = _description(note, AppStrings.transfer);
      await _ledger.addEntry(
        accountId: from.id,
        amount: amount,
        direction: LedgerDirection.moneyOut,
        type: LedgerType.transfer,
        occurredAt: occurredAt,
        description: description,
        reference: to.name,
        transferGroup: group,
      );
      await _ledger.addEntry(
        accountId: to.id,
        amount: amount,
        direction: LedgerDirection.moneyIn,
        type: LedgerType.transfer,
        occurredAt: occurredAt,
        description: description,
        reference: from.name,
        transferGroup: group,
      );
    });
  }

  Future<void> cancelLedgerTransaction(LedgerEntry entry) {
    return _db.transaction(() async {
      if (entry.reversalOfId != null) {
        throw const AlreadyReversedException();
      }
      switch (entry.type) {
        case LedgerType.deposit:
        case LedgerType.withdrawal:
          await _reverseOwnerEntry(entry);
        case LedgerType.transfer:
          await _reverseTransfer(entry);
        default:
          throw const InvalidCorrectionException();
      }
    });
  }

  Future<void> _reverseOwnerEntry(LedgerEntry entry) async {
    final existing = await (_db.select(
      _db.ledgerEntries,
    )..where((t) => t.reversalOfId.equals(entry.id))).getSingleOrNull();
    if (existing != null) throw const AlreadyReversedException();
    final isDeposit = entry.type == LedgerType.deposit;
    await _ledger.addEntry(
      accountId: entry.accountId,
      amount: entry.amount,
      direction: isDeposit ? LedgerDirection.moneyOut : LedgerDirection.moneyIn,
      type: entry.type,
      occurredAt: DateTime.now(),
      description: isDeposit
          ? AppStrings.depositCancelled
          : AppStrings.withdrawalCancelled,
      reference: '#${entry.id}',
      reversalOfId: entry.id,
    );
  }

  Future<void> _reverseTransfer(LedgerEntry entry) async {
    final group = entry.transferGroup;
    if (group == null) throw const InvalidCorrectionException();
    final rows = await (_db.select(
      _db.ledgerEntries,
    )..where((t) => t.transferGroup.equals(group))).get();
    if (rows.any((row) => row.reversalOfId != null)) {
      throw const AlreadyReversedException();
    }
    final originalOut = rows
        .where(
          (row) =>
              row.reversalOfId == null &&
              row.direction == LedgerDirection.moneyOut,
        )
        .firstOrNull;
    final originalIn = rows
        .where(
          (row) =>
              row.reversalOfId == null &&
              row.direction == LedgerDirection.moneyIn,
        )
        .firstOrNull;
    if (originalOut == null || originalIn == null) {
      throw const InvalidCorrectionException();
    }
    await _ledger.addEntry(
      accountId: originalOut.accountId,
      amount: originalOut.amount,
      direction: LedgerDirection.moneyIn,
      type: LedgerType.transfer,
      occurredAt: DateTime.now(),
      description: AppStrings.transferCancelled,
      reference: originalOut.reference,
      transferGroup: group,
      reversalOfId: originalOut.id,
    );
    await _ledger.addEntry(
      accountId: originalIn.accountId,
      amount: originalIn.amount,
      direction: LedgerDirection.moneyOut,
      type: LedgerType.transfer,
      occurredAt: DateTime.now(),
      description: AppStrings.transferCancelled,
      reference: originalIn.reference,
      transferGroup: group,
      reversalOfId: originalIn.id,
    );
  }

  String _description(String? note, String fallback) {
    final text = note?.trim() ?? '';
    return text.isEmpty ? fallback : text;
  }
}

import '../local/app_database.dart';

class AccountBalance {
  const AccountBalance({required this.account, required this.balance});

  final Account account;
  final int balance;
}

class AccountsOverview {
  const AccountsOverview({
    required this.balances,
    required this.totalBalance,
    required this.todayReceived,
    required this.todayPaid,
    required this.todayExpenses,
    required this.startedAt,
  });

  final List<AccountBalance> balances;
  final int totalBalance;
  final int todayReceived;
  final int todayPaid;
  final int todayExpenses;
  final DateTime startedAt;

  List<Account> get accounts => [for (final item in balances) item.account];
}

class LedgerRow {
  const LedgerRow({
    required this.entry,
    required this.account,
    this.reversed = false,
  });

  final LedgerEntry entry;
  final Account account;
  final bool reversed;
}

class LedgerFilter {
  const LedgerFilter({
    this.from,
    this.to,
    this.accountId,
    this.type,
    this.search = '',
  });

  final DateTime? from;
  final DateTime? to;
  final int? accountId;
  final LedgerType? type;
  final String search;
}

class ExpenseRecord {
  const ExpenseRecord({
    required this.expense,
    required this.category,
    required this.account,
  });

  final Expense expense;
  final ExpenseCategory category;
  final Account account;
}

class ExpenseFilter {
  const ExpenseFilter({this.categoryId, this.from, this.to});

  final int? categoryId;
  final DateTime? from;
  final DateTime? to;
}

class ExpenseInput {
  const ExpenseInput({
    required this.categoryId,
    required this.accountId,
    required this.amount,
    required this.spentAt,
    this.note,
  });

  final int categoryId;
  final int accountId;
  final int amount;
  final DateTime spentAt;
  final String? note;
}

int? defaultAccountId(List<Account> accounts) {
  if (accounts.isEmpty) return null;
  return accounts
      .firstWhere(
        (account) => account.kind == AccountKind.cash,
        orElse: () => accounts.first,
      )
      .id;
}

class InvalidAmountException implements Exception {
  const InvalidAmountException();
}

class InvalidAccountException implements Exception {
  const InvalidAccountException();
}

class InvalidExpenseException implements Exception {
  const InvalidExpenseException();
}

class SameAccountTransferException implements Exception {
  const SameAccountTransferException();
}

class InsufficientBalanceException implements Exception {
  const InsufficientBalanceException(this.accountName);

  final String accountName;
}

class OpeningBalanceTooLowException implements Exception {
  const OpeningBalanceTooLowException(this.accountName);

  final String accountName;
}

class TransactionBeforeStartException implements Exception {
  const TransactionBeforeStartException(this.startDate);

  final DateTime startDate;
}

class AlreadyReversedException implements Exception {
  const AlreadyReversedException();
}

class InvalidCorrectionException implements Exception {
  const InvalidCorrectionException();
}

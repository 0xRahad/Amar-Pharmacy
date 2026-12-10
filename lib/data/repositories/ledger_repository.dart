import 'package:drift/drift.dart';

import '../../core/localization/bn_strings.dart';
import '../local/app_database.dart';
import '../models/account_models.dart';

class LedgerRepository {
  LedgerRepository(this._db);

  final AppDatabase _db;

  Future<Account> requireAccount(int accountId) async {
    final account = await (_db.select(
      _db.accounts,
    )..where((t) => t.id.equals(accountId))).getSingleOrNull();
    if (account == null) throw const InvalidAccountException();
    return account;
  }

  Future<int> cashAccountId() async {
    final account = await (_db.select(
      _db.accounts,
    )..where((t) => t.kind.equalsValue(AccountKind.cash))).getSingleOrNull();
    if (account == null) throw const InvalidAccountException();
    return account.id;
  }

  Future<DateTime> accountingStartDate() async {
    final rows = await _db.select(_db.accounts).get();
    final now = DateTime.now();
    final earliest = rows.isEmpty
        ? now
        : rows
              .map((account) => account.createdAt)
              .reduce((left, right) => left.isBefore(right) ? left : right);
    return DateTime(earliest.year, earliest.month, earliest.day);
  }

  Future<int> balance(int accountId) async {
    final account = await requireAccount(accountId);
    final incoming = await _sum(accountId, LedgerDirection.moneyIn);
    final outgoing = await _sum(accountId, LedgerDirection.moneyOut);
    return account.openingBalance + incoming - outgoing;
  }

  Future<int> _sum(int accountId, LedgerDirection direction) async {
    final total = _db.ledgerEntries.amount.sum();
    final row =
        await (_db.selectOnly(_db.ledgerEntries)
              ..addColumns([total])
              ..where(
                _db.ledgerEntries.accountId.equals(accountId) &
                    _db.ledgerEntries.direction.equalsValue(direction),
              ))
            .getSingle();
    return (row.read(total) ?? 0).toInt();
  }

  Future<int> addEntry({
    required int accountId,
    required int amount,
    required LedgerDirection direction,
    required LedgerType type,
    required DateTime occurredAt,
    required String description,
    String? reference,
    String? transferGroup,
    int? reversalOfId,
  }) async {
    if (amount <= 0) throw const InvalidAmountException();
    final startDate = await accountingStartDate();
    final entryDate = DateTime(
      occurredAt.year,
      occurredAt.month,
      occurredAt.day,
    );
    if (entryDate.isBefore(startDate)) {
      throw TransactionBeforeStartException(startDate);
    }
    final account = await requireAccount(accountId);
    if (direction == LedgerDirection.moneyOut) {
      final available = await balance(accountId);
      if (available < amount) {
        throw InsufficientBalanceException(account.name);
      }
    }
    return _db
        .into(_db.ledgerEntries)
        .insert(
          LedgerEntriesCompanion.insert(
            accountId: accountId,
            direction: direction,
            amount: amount,
            type: type,
            occurredAt: occurredAt,
            description: description,
            reference: Value(reference),
            transferGroup: Value(transferGroup),
            reversalOfId: Value(reversalOfId),
          ),
        );
  }

  Future<List<LedgerRow>> entries(LedgerFilter filter) async {
    final query =
        _db.select(_db.ledgerEntries).join([
          innerJoin(
            _db.accounts,
            _db.accounts.id.equalsExp(_db.ledgerEntries.accountId),
          ),
        ])..orderBy([
          OrderingTerm.desc(_db.ledgerEntries.occurredAt),
          OrderingTerm.desc(_db.ledgerEntries.id),
        ]);

    Expression<bool>? condition;
    if (filter.from != null) {
      condition = _db.ledgerEntries.occurredAt.isBiggerOrEqualValue(
        filter.from!,
      );
    }
    if (filter.to != null) {
      final next = _db.ledgerEntries.occurredAt.isSmallerThanValue(filter.to!);
      condition = condition == null ? next : condition & next;
    }
    if (filter.accountId != null) {
      final next = _db.ledgerEntries.accountId.equals(filter.accountId!);
      condition = condition == null ? next : condition & next;
    }
    if (filter.type != null) {
      final next = _db.ledgerEntries.type.equalsValue(filter.type!);
      condition = condition == null ? next : condition & next;
    }
    if (condition != null) query.where(condition);

    final reversalRows =
        await (_db.selectOnly(_db.ledgerEntries)
              ..addColumns([
                _db.ledgerEntries.reversalOfId,
                _db.ledgerEntries.transferGroup,
              ])
              ..where(_db.ledgerEntries.reversalOfId.isNotNull()))
            .get();
    final reversedIds = <int>{};
    final reversedGroups = <String>{};
    for (final row in reversalRows) {
      final reversalOf = row.read(_db.ledgerEntries.reversalOfId);
      if (reversalOf != null) reversedIds.add(reversalOf);
      final group = row.read(_db.ledgerEntries.transferGroup);
      if (group != null) reversedGroups.add(group);
    }

    final rows = <LedgerRow>[];
    for (final row in await query.get()) {
      final entry = row.readTable(_db.ledgerEntries);
      final reversed =
          entry.reversalOfId == null &&
          (reversedIds.contains(entry.id) ||
              (entry.transferGroup != null &&
                  reversedGroups.contains(entry.transferGroup)));
      rows.add(
        LedgerRow(
          entry: entry,
          account: row.readTable(_db.accounts),
          reversed: reversed,
        ),
      );
    }

    final term = filter.search.trim().toLowerCase();
    if (term.isEmpty) return rows;
    return rows.where((row) {
      final entry = row.entry;
      final description = entry.description;
      final accountName = row.account.name;
      final reference = entry.reference ?? '';
      final candidates = [
        description,
        bnStrings[description] ?? '',
        accountName,
        bnStrings[accountName] ?? '',
        reference,
      ];
      return candidates.any((value) => value.toLowerCase().contains(term));
    }).toList();
  }

  Stream<List<LedgerRow>> watchEntries(LedgerFilter filter) async* {
    yield await entries(filter);
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([_db.ledgerEntries, _db.accounts]),
    )) {
      yield await entries(filter);
    }
  }
}

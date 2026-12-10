import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/app_database.dart';
import '../../../data/models/account_models.dart';
import '../../../data/providers.dart';

typedef LedgerQuery = ({
  DateTime? from,
  DateTime? to,
  int? accountId,
  LedgerType? type,
  String search,
});

typedef ExpenseQuery = ({int? categoryId, DateTime? from, DateTime? to});

final accountsOverviewProvider = StreamProvider.autoDispose<AccountsOverview>(
  (ref) => ref.watch(accountsRepositoryProvider).watchOverview(),
);

final ledgerProvider = StreamProvider.autoDispose
    .family<List<LedgerRow>, LedgerQuery>(
      (ref, query) => ref
          .watch(ledgerRepositoryProvider)
          .watchEntries(
            LedgerFilter(
              from: query.from,
              to: query.to,
              accountId: query.accountId,
              type: query.type,
              search: query.search,
            ),
          ),
    );

final expenseCategoriesProvider =
    StreamProvider.autoDispose<List<ExpenseCategory>>(
      (ref) => ref.watch(expenseRepositoryProvider).watchCategories(),
    );

final expenseListProvider = StreamProvider.autoDispose
    .family<List<ExpenseRecord>, ExpenseQuery>(
      (ref, query) => ref
          .watch(expenseRepositoryProvider)
          .watchExpenses(
            ExpenseFilter(
              categoryId: query.categoryId,
              from: query.from,
              to: query.to,
            ),
          ),
    );

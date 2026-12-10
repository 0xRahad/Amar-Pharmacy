import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/localization/translator.dart';
import '../core/utils/money.dart';
import 'local/app_database.dart';
import 'repositories/account_repository.dart';
import 'repositories/accounts_repository.dart';
import 'repositories/expense_repository.dart';
import 'repositories/ledger_repository.dart';
import 'repositories/medicine_repository.dart';
import 'repositories/party_repository.dart';
import 'repositories/purchase_repository.dart';
import 'repositories/report_repository.dart';
import 'repositories/sale_repository.dart';
import 'repositories/settings_repository.dart';
import 'repositories/sync_repository.dart';
import 'sync/auto_sync.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final databaseCloseProvider = Provider<Future<void> Function()>((ref) {
  var closed = false;
  return () async {
    if (closed) return;
    closed = true;
    await ref.read(databaseProvider).close();
  };
});

final medicineRepositoryProvider = Provider<MedicineRepository>(
  (ref) => MedicineRepository(ref.watch(databaseProvider)),
);

final purchaseRepositoryProvider = Provider<PurchaseRepository>(
  (ref) => PurchaseRepository(ref.watch(databaseProvider)),
);

final partyRepositoryProvider = Provider<PartyRepository>(
  (ref) => PartyRepository(ref.watch(databaseProvider)),
);

final saleRepositoryProvider = Provider<SaleRepository>(
  (ref) => SaleRepository(ref.watch(databaseProvider)),
);

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(
    ref.watch(databaseProvider),
    ref.watch(settingsRepositoryProvider),
  ),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

final syncRepositoryProvider = Provider<SyncRepository>(
  (ref) => SyncRepository(ref.watch(databaseProvider)),
);

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(databaseProvider)),
);

final ledgerRepositoryProvider = Provider<LedgerRepository>(
  (ref) => LedgerRepository(ref.watch(databaseProvider)),
);

final accountsRepositoryProvider = Provider<AccountsRepository>(
  (ref) => AccountsRepository(ref.watch(databaseProvider)),
);

final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => ExpenseRepository(ref.watch(databaseProvider)),
);

final accountsProvider = StreamProvider<List<Account>>(
  (ref) => ref.watch(accountsRepositoryProvider).watchAccounts(),
);

final accountBalanceProvider = StreamProvider.autoDispose.family<int, int>(
  (ref, accountId) =>
      ref.watch(accountsRepositoryProvider).watchBalance(accountId),
);

final settingsProvider = StreamProvider<StoreSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).watch().map((settings) {
    Translator.language = settings.language;
    Money.symbol = settings.currencySymbol;
    return settings;
  }),
);

final languageProvider = Provider<AppLanguage>(
  (ref) => ref.watch(settingsProvider).value?.language ?? Translator.language,
);

final autoSyncProvider = Provider.autoDispose<AutoSync>((ref) {
  final service = AutoSync(
    ref.watch(databaseProvider),
    ref.watch(syncRepositoryProvider),
    ref.watch(settingsRepositoryProvider),
  )..start();
  ref.onDispose(service.dispose);
  return service;
});

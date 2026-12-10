import 'dart:async';

import 'package:drift/drift.dart';

import '../local/app_database.dart';
import '../remote/supabase_service.dart';
import '../repositories/settings_repository.dart';
import '../repositories/sync_repository.dart';

class AutoSync {
  AutoSync(this._db, this._sync, this._settings);

  static const Duration _debounce = Duration(seconds: 8);
  static const Duration _retry = Duration(seconds: 60);

  final AppDatabase _db;
  final SyncRepository _sync;
  final SettingsRepository _settings;

  StreamSubscription<Set<TableUpdate>>? _subscription;
  Timer? _timer;
  bool _running = false;
  bool _disposed = false;

  void start() {
    _subscription = _db
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            _db.medicines,
            _db.batches,
            _db.parties,
            _db.purchases,
            _db.purchaseItems,
            _db.sales,
            _db.saleItems,
            _db.payments,
            _db.openingDueAdjustments,
            _db.accounts,
            _db.accountOpeningAdjustments,
            _db.ledgerEntries,
            _db.expenseCategories,
            _db.expenses,
          ]),
        )
        .listen((_) => _schedule(_debounce));
    _schedule(const Duration(seconds: 3));
  }

  void _schedule(Duration delay) {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(delay, _run);
  }

  Future<void> _run() async {
    if (_running || _disposed || SupabaseService.currentUser == null) return;
    _running = true;
    try {
      final settings = await _settings.load();
      if (settings.lastSyncedAt == null && await _sync.remoteExists()) return;
      await _sync.upload();
      await _settings.markSynced(DateTime.now());
    } catch (_) {
      _schedule(_retry);
    } finally {
      _running = false;
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _subscription?.cancel();
  }
}

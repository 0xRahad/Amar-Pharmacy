class SyncService {
  SyncService._();

  static SyncService? _instance;

  static SyncService get instance {
    return _instance ??= SyncService._();
  }

  bool _isSyncing = false;

  bool get isSyncing => _isSyncing;

  Future<void> sync() async {
    if (_isSyncing) return;

    _isSyncing = true;
    try {
      await _pushLocalChanges();
      await _pullRemoteChanges();
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _pushLocalChanges() async {}

  Future<void> _pullRemoteChanges() async {}
}

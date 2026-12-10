import '../../core/constants/app_constants.dart';
import '../../core/constants/medicine_options.dart';
import '../../core/localization/translator.dart';
import '../local/app_database.dart';

class StoreSettings {
  const StoreSettings({
    this.lowStockThreshold = AppConstants.lowStockThreshold,
    this.expiryWarningDays = AppConstants.expiryWarningDays,
    this.language = AppLanguage.english,
    this.currencySymbol = AppConstants.currency,
    this.defaultTabletsPerStrip = MedicineOptions.defaultTabletsPerStrip,
    this.lastSyncedAt,
  });

  final int lowStockThreshold;
  final int expiryWarningDays;
  final AppLanguage language;
  final String currencySymbol;
  final int defaultTabletsPerStrip;
  final DateTime? lastSyncedAt;

  StoreSettings copyWith({
    int? lowStockThreshold,
    int? expiryWarningDays,
    AppLanguage? language,
    String? currencySymbol,
    int? defaultTabletsPerStrip,
    DateTime? lastSyncedAt,
  }) => StoreSettings(
    lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
    expiryWarningDays: expiryWarningDays ?? this.expiryWarningDays,
    language: language ?? this.language,
    currencySymbol: currencySymbol ?? this.currencySymbol,
    defaultTabletsPerStrip:
        defaultTabletsPerStrip ?? this.defaultTabletsPerStrip,
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
  );
}

class SettingsRepository {
  SettingsRepository(this._db);

  static const String _lowStockKey = 'low_stock_threshold';
  static const String _expiryDaysKey = 'expiry_warning_days';
  static const String _languageKey = 'language';
  static const String _currencyKey = 'currency';
  static const String _tabletsKey = 'default_tablets';
  static const String _syncedKey = 'last_synced';

  final AppDatabase _db;

  StoreSettings? _cached;

  StoreSettings _parse(List<SettingEntry> entries) {
    final values = {for (final e in entries) e.key: e.value};
    const defaults = StoreSettings();
    final synced = int.tryParse(values[_syncedKey] ?? '');
    return StoreSettings(
      lowStockThreshold:
          int.tryParse(values[_lowStockKey] ?? '') ??
          defaults.lowStockThreshold,
      expiryWarningDays:
          int.tryParse(values[_expiryDaysKey] ?? '') ??
          defaults.expiryWarningDays,
      language: AppLanguage.fromCode(values[_languageKey]),
      currencySymbol: values[_currencyKey] ?? defaults.currencySymbol,
      defaultTabletsPerStrip:
          int.tryParse(values[_tabletsKey] ?? '') ??
          defaults.defaultTabletsPerStrip,
      lastSyncedAt: synced == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(synced),
    );
  }

  Stream<StoreSettings> watch() =>
      _db.select(_db.appSettings).watch().map((entries) {
        final settings = _parse(entries);
        _cached = settings;
        return settings;
      });

  Future<StoreSettings> load() async {
    final cached = _cached;
    if (cached != null) return cached;
    final settings = _parse(await _db.select(_db.appSettings).get());
    _cached = settings;
    return settings;
  }

  Future<void> _put(Map<String, String> values) async {
    _cached = null;
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.appSettings, [
        for (final entry in values.entries)
          AppSettingsCompanion.insert(key: entry.key, value: entry.value),
      ]);
    });
  }

  Future<void> save(StoreSettings settings) => _put({
    _lowStockKey: '${settings.lowStockThreshold}',
    _expiryDaysKey: '${settings.expiryWarningDays}',
    _currencyKey: settings.currencySymbol,
    _tabletsKey: '${settings.defaultTabletsPerStrip}',
  });

  Future<void> setLanguage(AppLanguage language) =>
      _put({_languageKey: language.code});

  Future<void> markSynced(DateTime time) =>
      _put({_syncedKey: '${time.millisecondsSinceEpoch}'});
}

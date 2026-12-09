import '../../core/constants/app_constants.dart';
import '../local/app_database.dart';

class StoreSettings {
  const StoreSettings({
    this.lowStockThreshold = AppConstants.lowStockThreshold,
    this.expiryWarningDays = AppConstants.expiryWarningDays,
  });

  final int lowStockThreshold;
  final int expiryWarningDays;
}

class SettingsRepository {
  SettingsRepository(this._db);

  static const String _lowStockKey = 'low_stock_threshold';
  static const String _expiryDaysKey = 'expiry_warning_days';

  final AppDatabase _db;

  StoreSettings _parse(List<SettingEntry> entries) {
    final values = {for (final e in entries) e.key: e.value};
    const defaults = StoreSettings();
    return StoreSettings(
      lowStockThreshold:
          int.tryParse(values[_lowStockKey] ?? '') ??
          defaults.lowStockThreshold,
      expiryWarningDays:
          int.tryParse(values[_expiryDaysKey] ?? '') ??
          defaults.expiryWarningDays,
    );
  }

  Stream<StoreSettings> watch() =>
      _db.select(_db.appSettings).watch().map(_parse);

  Future<StoreSettings> load() async =>
      _parse(await _db.select(_db.appSettings).get());

  Future<void> save(StoreSettings settings) {
    return _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.appSettings, [
        AppSettingsCompanion.insert(
          key: _lowStockKey,
          value: '${settings.lowStockThreshold}',
        ),
        AppSettingsCompanion.insert(
          key: _expiryDaysKey,
          value: '${settings.expiryWarningDays}',
        ),
      ]);
    });
  }
}

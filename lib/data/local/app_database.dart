class AppDatabase {
  AppDatabase._();

  static AppDatabase? _instance;

  static AppDatabase get instance {
    return _instance ??= AppDatabase._();
  }

  Future<void> init() async {}

  Future<void> close() async {}
}

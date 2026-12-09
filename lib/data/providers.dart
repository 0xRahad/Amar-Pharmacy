import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local/app_database.dart';
import 'repositories/medicine_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final medicineRepositoryProvider = Provider<MedicineRepository>(
  (ref) => MedicineRepository(ref.watch(databaseProvider)),
);

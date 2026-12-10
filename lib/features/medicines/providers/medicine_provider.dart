import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/medicine_models.dart';
import '../../../data/providers.dart';

class MedicineSearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void update(String value) => state = value;
}

final medicineSearchProvider = NotifierProvider<MedicineSearchNotifier, String>(
  MedicineSearchNotifier.new,
);

final medicineSummariesProvider =
    StreamProvider.autoDispose<List<MedicineSummary>>((ref) {
      final query = ref.watch(medicineSearchProvider);
      return ref.watch(medicineRepositoryProvider).watchSummaries(query);
    });

final medicineDetailProvider = FutureProvider.autoDispose
    .family<MedicineDetail?, int>(
      (ref, id) => ref.watch(medicineRepositoryProvider).getDetail(id),
    );

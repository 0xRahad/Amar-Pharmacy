import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/medicine_models.dart';
import '../../../data/providers.dart';

class MedicineSearchNotifier extends Notifier<String> {
  Timer? _timer;

  @override
  String build() {
    ref.onDispose(() => _timer?.cancel());
    return '';
  }

  void update(String value) {
    _timer?.cancel();
    if (value.trim().isEmpty) {
      state = '';
      return;
    }
    _timer = Timer(const Duration(milliseconds: 300), () => state = value);
  }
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

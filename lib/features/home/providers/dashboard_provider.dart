import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/report_models.dart';
import '../../../data/providers.dart';

final dashboardProvider = FutureProvider.autoDispose<DashboardData>(
  (ref) => ref.watch(reportRepositoryProvider).dashboard(),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/purchase_models.dart';
import '../../../data/models/report_models.dart';
import '../../../data/providers.dart';

final reportSummaryProvider = FutureProvider.autoDispose
    .family<ReportSummary, ReportPeriod>(
      (ref, period) => ref.watch(reportRepositoryProvider).summary(period),
    );

final reportSalesProvider = FutureProvider.autoDispose
    .family<List<RecentSale>, ReportPeriod>((ref, period) {
      final repository = ref.watch(reportRepositoryProvider);
      final (from, to) = repository.range(period);
      return repository.recentSales(from: from, to: to);
    });

final reportPurchasesProvider = FutureProvider.autoDispose
    .family<List<PurchaseSummary>, ReportPeriod>((ref, period) {
      final repository = ref.watch(reportRepositoryProvider);
      final (from, to) = repository.range(period);
      return repository.purchases(from, to);
    });

final reportStockProvider = FutureProvider.autoDispose<List<StockItem>>(
  (ref) => ref
      .watch(reportRepositoryProvider)
      .lowStock(threshold: null, byName: true),
);

final reportExpiryProvider = FutureProvider.autoDispose<List<ExpiringBatch>>(
  (ref) => ref.watch(reportRepositoryProvider).expiring(),
);

final reportDuesProvider = FutureProvider.autoDispose<List<PartyDue>>(
  (ref) => ref.watch(reportRepositoryProvider).dues(),
);

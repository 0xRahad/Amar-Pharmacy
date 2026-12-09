import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/app_database.dart';
import '../../../data/models/report_models.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/app_segmented_toggle.dart';
import '../../../shared/widgets/empty_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/report_provider.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../core/localization/translator.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  static const Map<ReportPeriod, String> _periodLabels = {
    ReportPeriod.today: AppStrings.today,
    ReportPeriod.week: AppStrings.last7Days,
    ReportPeriod.month: AppStrings.thisMonth,
    ReportPeriod.year: AppStrings.thisYear,
  };
  static const List<String> _tabs = [
    AppStrings.sales,
    AppStrings.purchases,
    AppStrings.stock,
    AppStrings.expiry,
    AppStrings.dues,
  ];

  final ScrollController _scroll = ScrollController();
  ReportPeriod _period = ReportPeriod.month;
  int _tab = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  (String, StatusBadgeTone) _payment(int total, int paid) {
    if (total - paid <= 0) return (AppStrings.paid, StatusBadgeTone.success);
    if (paid <= 0) return (AppStrings.due, StatusBadgeTone.error);
    return (AppStrings.partial, StatusBadgeTone.warning);
  }

  @override
  Widget build(BuildContext context) {
    final periods = ReportPeriod.values;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.reports,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            AppSegmentedToggle(
              options: [for (final p in periods) _periodLabels[p]!],
              selectedIndex: periods.indexOf(_period),
              onChanged: (index) => setState(() => _period = periods[index]),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _stats(),
        const SizedBox(height: AppSpacing.lg),
        Align(
          alignment: Alignment.centerLeft,
          child: AppSegmentedToggle(
            options: _tabs,
            selectedIndex: _tab,
            onChanged: (index) => setState(() => _tab = index),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Expanded(child: _report()),
      ],
    );
  }

  Widget _stats() {
    final summary = ref.watch(reportSummaryProvider(_period)).value;
    final caption = _periodLabels[_period]!;
    const stagger = Duration(milliseconds: 60);

    StatCard card(
      String label,
      String value,
      IconData icon,
      int index, {
      bool highlighted = false,
    }) => StatCard(
      label: label,
      value: value,
      icon: icon,
      caption: caption,
      highlighted: highlighted,
      delay: stagger * index,
    );

    Widget slot(Widget child) => Expanded(child: child);

    return Row(
      children: [
        slot(
          card(
            AppStrings.sales,
            Money.format(summary?.sales.sales ?? 0),
            Icons.payments_outlined,
            0,
            highlighted: true,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        slot(
          card(
            AppStrings.profit,
            Money.format(summary?.sales.profit ?? 0),
            Icons.savings_outlined,
            1,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        slot(
          card(
            AppStrings.purchases,
            Money.format(summary?.purchases ?? 0),
            Icons.inventory_2_outlined,
            2,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        slot(
          card(
            AppStrings.invoices,
            '${summary?.sales.count ?? 0}',
            Icons.receipt_long_outlined,
            3,
          ),
        ),
      ],
    );
  }

  int get _lowStock =>
      ref.watch(settingsProvider).value?.lowStockThreshold ??
      const StoreSettings().lowStockThreshold;

  Widget _report() {
    return switch (_tab) {
      0 => _async(
        ref.watch(reportSalesProvider(_period)),
        columns: const [
          AppTableColumn(label: AppStrings.date, flex: 2),
          AppTableColumn(label: AppStrings.invoice, flex: 2),
          AppTableColumn(label: AppStrings.customer, flex: 2),
          AppTableColumn(label: AppStrings.total),
          AppTableColumn(label: AppStrings.paid),
        ],
        row: (RecentSale sale) {
          final (label, tone) = _payment(sale.total, sale.paid);
          return AppTableRowData(
            cells: [
              AppFormat.date.format(sale.soldAt),
              sale.invoiceNumber,
              sale.customerName ?? AppStrings.walkIn,
              Money.format(sale.total),
              Money.format(sale.paid),
            ],
            status: label,
            statusTone: tone,
          );
        },
      ),
      1 => _async(
        ref.watch(reportPurchasesProvider(_period)),
        columns: const [
          AppTableColumn(label: AppStrings.date, flex: 2),
          AppTableColumn(label: AppStrings.supplier, flex: 3),
          AppTableColumn(label: AppStrings.total),
          AppTableColumn(label: AppStrings.paid),
        ],
        row: (summary) {
          final purchase = summary.purchase;
          final (label, tone) = _payment(
            purchase.totalAmount,
            purchase.paidAmount,
          );
          return AppTableRowData(
            cells: [
              AppFormat.date.format(purchase.purchasedAt),
              summary.supplierName ?? AppStrings.walkIn,
              Money.format(purchase.totalAmount),
              Money.format(purchase.paidAmount),
            ],
            status: label,
            statusTone: tone,
          );
        },
      ),
      2 => _async(
        ref.watch(reportStockProvider),
        columns: const [
          AppTableColumn(label: AppStrings.medicines, flex: 3),
          AppTableColumn(label: AppStrings.stock, flex: 2),
          AppTableColumn(label: AppStrings.stockValue, flex: 2),
        ],
        row: (StockItem item) {
          final (label, tone) = item.stock <= 0
              ? (AppStrings.outOfStock, StatusBadgeTone.error)
              : item.stock <= _lowStock
              ? (AppStrings.lowStock, StatusBadgeTone.warning)
              : (AppStrings.inStock, StatusBadgeTone.success);
          return AppTableRowData(
            cells: [
              item.medicineName,
              '${item.stock} ${tr(item.unit)}',
              Money.format(item.value),
            ],
            status: label,
            statusTone: tone,
          );
        },
      ),
      3 => _async(
        ref.watch(reportExpiryProvider),
        columns: const [
          AppTableColumn(label: AppStrings.medicines, flex: 3),
          AppTableColumn(label: AppStrings.batchNumber, flex: 2),
          AppTableColumn(label: AppStrings.quantity, flex: 2),
          AppTableColumn(label: AppStrings.expiryDate, flex: 2),
        ],
        row: (ExpiringBatch batch) {
          final expired = batch.expiryDate.isBefore(DateTime.now());
          return AppTableRowData(
            cells: [
              batch.medicineName,
              batch.batchNumber,
              '${batch.quantity} ${tr(batch.unit)}',
              AppFormat.date.format(batch.expiryDate),
            ],
            status: expired ? AppStrings.expired : AppStrings.expiringSoon,
            statusTone: expired
                ? StatusBadgeTone.error
                : StatusBadgeTone.warning,
          );
        },
      ),
      _ => _async(
        ref.watch(reportDuesProvider),
        columns: const [
          AppTableColumn(label: AppStrings.name, flex: 3),
          AppTableColumn(label: AppStrings.phone, flex: 2),
          AppTableColumn(label: AppStrings.dueAmount, flex: 2),
        ],
        row: (PartyDue party) {
          final receive = party.type == PartyType.customer;
          return AppTableRowData(
            cells: [party.name, party.phone ?? '—', Money.format(party.due)],
            status: receive ? AppStrings.youReceive : AppStrings.youPay,
            statusTone: receive
                ? StatusBadgeTone.success
                : StatusBadgeTone.warning,
          );
        },
      ),
    };
  }

  Widget _async<T>(
    AsyncValue<List<T>> value, {
    required List<AppTableColumn> columns,
    required AppTableRowData Function(T item) row,
  }) {
    return value.when(
      loading: () => const LoadingView(),
      error: (_, _) => const EmptyView(message: AppStrings.somethingWentWrong),
      data: (items) {
        if (items.isEmpty) return const EmptyView(message: AppStrings.noData);
        return Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.only(
              right: AppSpacing.sm,
              bottom: AppSpacing.xl,
            ),
            child: AppDataTable(
              columns: columns,
              rows: items.map(row).toList(),
            ),
          ),
        );
      },
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../data/models/report_models.dart';
import '../../../shared/widgets/alert_list.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/empty_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/sales_chart.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/dashboard_provider.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../core/localization/translator.dart';

class DashboardView extends ConsumerStatefulWidget {
  const DashboardView({super.key, required this.onViewAll});

  final VoidCallback onViewAll;

  @override
  ConsumerState<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<DashboardView> {
  static const double _chartHeight = 380;
  static const Duration _stagger = Duration(milliseconds: 80);
  static const int _soonDays = 30;
  static const int _warningDays = 60;

  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ref
        .watch(dashboardProvider)
        .when(
          loading: () => const LoadingView(),
          error: (_, _) =>
              const EmptyView(message: AppStrings.somethingWentWrong),
          data: _content,
        );
  }

  Widget _content(DashboardData data) {
    return Scrollbar(
      controller: _scroll,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.only(
          right: AppSpacing.sm,
          bottom: AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _stats(data),
            const SizedBox(height: AppSpacing.lg),
            _chartRow(data),
            const SizedBox(height: AppSpacing.lg),
            _tableRow(data),
          ],
        ),
      ),
    );
  }

  String? _trend(int today, int yesterday) {
    if (yesterday <= 0) return null;
    final change = (today - yesterday) / yesterday * 100;
    return '${change.abs().toStringAsFixed(1)}%';
  }

  AlertListItem _expiringItem(ExpiringBatch batch) {
    final days = batch.expiryDate.difference(DateTime.now()).inDays;
    final expired = batch.expiryDate.isBefore(DateTime.now());
    return AlertListItem(
      title: batch.medicineName,
      subtitle:
          '${tr(AppStrings.batchLabel).replaceFirst('%s', batch.batchNumber)} · ${batch.quantity} ${tr(batch.unit)}',
      badge: expired
          ? AppStrings.expired
          : tr(AppStrings.daysLeft).replaceFirst('%s', '${days + 1}'),
      tone: expired || days <= _soonDays
          ? StatusBadgeTone.error
          : days <= _warningDays
          ? StatusBadgeTone.warning
          : StatusBadgeTone.info,
    );
  }

  AlertListItem _lowStockItem(StockItem item) {
    return AlertListItem(
      title: item.medicineName,
      subtitle: tr(item.unit),
      badge: tr(AppStrings.unitsLeft).replaceFirst('%s', '${item.stock}'),
      tone: item.stock <= 0 ? StatusBadgeTone.error : StatusBadgeTone.warning,
    );
  }

  AppTableRowData _saleRow(RecentSale sale) {
    final due = sale.total - sale.paid;
    final (label, tone) = due <= 0
        ? (AppStrings.paid, StatusBadgeTone.success)
        : sale.paid <= 0
        ? (AppStrings.due, StatusBadgeTone.error)
        : (AppStrings.partial, StatusBadgeTone.warning);
    return AppTableRowData(
      cells: [
        sale.invoiceNumber,
        sale.customerName ?? AppStrings.walkIn,
        Money.format(sale.total),
      ],
      status: label,
      statusTone: tone,
    );
  }

  Widget _stats(DashboardData data) {
    final salesTrend = _trend(data.today.sales, data.yesterday.sales);
    final profitTrend = _trend(data.today.profit, data.yesterday.profit);

    return Row(
      children: [
        Expanded(
          child: StatCard(
            label: AppStrings.todaysSales,
            value: Money.format(data.today.sales),
            icon: Icons.payments_outlined,
            caption: AppStrings.sinceYesterday,
            trend: salesTrend,
            trendPositive: data.today.sales >= data.yesterday.sales,
            highlighted: true,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: StatCard(
            label: AppStrings.todaysProfit,
            value: Money.format(data.today.profit),
            icon: Icons.savings_outlined,
            caption: AppStrings.sinceYesterday,
            trend: profitTrend,
            trendPositive: data.today.profit >= data.yesterday.profit,
            delay: _stagger,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: StatCard(
            label: AppStrings.totalDue,
            value: Money.format(data.receivable),
            icon: Icons.account_balance_wallet_outlined,
            caption: AppStrings.receivable,
            delay: _stagger * 2,
          ),
        ),
      ],
    );
  }

  Widget _chartRow(DashboardData data) {
    final months = DateFormat.MMM();
    final year = DateTime.now().year;

    return SizedBox(
      height: _chartHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 3,
            child: SalesChart(
              title: AppStrings.salesOverview,
              periodLabel: '$year',
              bars: [
                for (var i = 0; i < data.monthlySales.length; i++)
                  ChartBarData(
                    label: months.format(DateTime(year, i + 1)),
                    value: data.monthlySales[i] / 100,
                  ),
              ],
              valueFormatter: (value) => Money.format((value * 100).round()),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            flex: 2,
            child: AlertList(
              title: AppStrings.expiringSoon,
              icon: Icons.hourglass_bottom_rounded,
              items: data.expiring.map(_expiringItem).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableRow(DashboardData data) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: data.recentSales.isEmpty
              ? const SizedBox(
                  height: 200,
                  child: EmptyView(message: AppStrings.noRecentSales),
                )
              : AppDataTable(
                  title: AppStrings.recentSales,
                  trailing: TextButton(
                    onPressed: widget.onViewAll,
                    child: const Text(AppStrings.viewAll),
                  ),
                  columns: const [
                    AppTableColumn(label: AppStrings.invoice, flex: 2),
                    AppTableColumn(label: AppStrings.customer, flex: 2),
                    AppTableColumn(label: AppStrings.total, flex: 2),
                  ],
                  rows: data.recentSales.map(_saleRow).toList(),
                ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          flex: 2,
          child: AlertList(
            title: AppStrings.lowStock,
            icon: Icons.inventory_outlined,
            iconColor: AppColors.error,
            items: data.lowStock.map(_lowStockItem).toList(),
          ),
        ),
      ],
    );
  }
}

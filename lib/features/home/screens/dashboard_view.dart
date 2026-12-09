import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/alert_list.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/sales_chart.dart';
import '../../../shared/widgets/stat_card.dart';
import '../data/dummy_home_data.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  static const double _chartHeight = 380;
  static const Duration _stagger = Duration(milliseconds: 80);

  static final NumberFormat _money = NumberFormat.decimalPattern();

  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            _stats(),
            const SizedBox(height: AppSpacing.lg),
            _chartRow(),
            const SizedBox(height: AppSpacing.lg),
            _tableRow(),
          ],
        ),
      ),
    );
  }

  Widget _stats() {
    return Row(
      children: [
        const Expanded(
          child: StatCard(
            label: AppStrings.todaysSales,
            value: DummyHomeData.todaysSales,
            icon: Icons.payments_outlined,
            caption: AppStrings.sinceYesterday,
            trend: DummyHomeData.salesTrend,
            highlighted: true,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        const Expanded(
          child: StatCard(
            label: AppStrings.todaysProfit,
            value: DummyHomeData.todaysProfit,
            icon: Icons.savings_outlined,
            caption: AppStrings.sinceYesterday,
            trend: DummyHomeData.profitTrend,
            delay: _stagger,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: StatCard(
            label: AppStrings.totalDue,
            value: DummyHomeData.totalDue,
            icon: Icons.account_balance_wallet_outlined,
            caption: AppStrings.sinceYesterday,
            trend: DummyHomeData.dueTrend,
            trendPositive: false,
            showTrendIcon: false,
            delay: _stagger * 2,
          ),
        ),
      ],
    );
  }

  Widget _chartRow() {
    return SizedBox(
      height: _chartHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 3,
            child: SalesChart(
              title: AppStrings.salesOverview,
              periodLabel: AppStrings.thisYear,
              bars: DummyHomeData.monthlySales,
              valueFormatter: (value) =>
                  '${DummyHomeData.currency} ${_money.format(value)}',
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          const Expanded(
            flex: 2,
            child: AlertList(
              title: AppStrings.expiringSoon,
              icon: Icons.hourglass_bottom_rounded,
              items: DummyHomeData.expiring,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: AppDataTable(
            title: AppStrings.recentSales,
            trailing: TextButton(
              onPressed: () {},
              child: const Text(AppStrings.viewAll),
            ),
            columns: const [
              AppTableColumn(label: AppStrings.invoice),
              AppTableColumn(label: AppStrings.customer, flex: 2),
              AppTableColumn(label: AppStrings.total),
            ],
            rows: DummyHomeData.recentSales(() {}),
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        const Expanded(
          flex: 2,
          child: AlertList(
            title: AppStrings.lowStock,
            icon: Icons.inventory_outlined,
            iconColor: AppColors.error,
            items: DummyHomeData.lowStock,
          ),
        ),
      ],
    );
  }
}

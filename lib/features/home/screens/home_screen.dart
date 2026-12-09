import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/layouts/desktop_shell.dart';
import '../../../shared/widgets/alert_list.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/app_sidebar.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../../../shared/widgets/sales_chart.dart';
import '../../../shared/widgets/stat_card.dart';
import '../data/dummy_home_data.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const double _chartHeight = 380;
  static const Duration _stagger = Duration(milliseconds: 80);

  static const List<SidebarItem> _items = [
    SidebarItem(
      id: 'home',
      label: AppStrings.home,
      icon: Icons.grid_view_rounded,
    ),
    SidebarItem(
      id: 'medicines',
      label: AppStrings.medicines,
      icon: Icons.medication_outlined,
    ),
    SidebarItem(
      id: 'sales',
      label: AppStrings.sales,
      icon: Icons.point_of_sale_rounded,
    ),
    SidebarItem(
      id: 'purchases',
      label: AppStrings.purchases,
      icon: Icons.inventory_2_outlined,
    ),
    SidebarItem(
      id: 'parties',
      label: AppStrings.parties,
      icon: Icons.groups_outlined,
    ),
    SidebarItem(
      id: 'reports',
      label: AppStrings.reports,
      icon: Icons.bar_chart_rounded,
    ),
  ];

  static const List<SidebarItem> _bottomItems = [
    SidebarItem(
      id: 'settings',
      label: AppStrings.settings,
      icon: Icons.settings_outlined,
    ),
  ];

  static final NumberFormat _money = NumberFormat.decimalPattern();

  final ScrollController _scroll = ScrollController();
  String _selected = 'home';

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DesktopShell(
      sidebar: AppSidebar(
        items: _items,
        bottomItems: _bottomItems,
        selectedId: _selected,
        onSelected: (id) => setState(() => _selected = id),
      ),
      topBar: AppTopBar(
        hintText: AppStrings.searchMedicine,
        newSaleLabel: AppStrings.newSale,
        alertCount:
            DummyHomeData.expiring.length + DummyHomeData.lowStock.length,
        onNewSale: () {},
        onAlerts: () {},
      ),
      child: Scrollbar(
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

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_motion.dart';
import '../../../shared/layouts/desktop_shell.dart';
import '../../../shared/widgets/app_sidebar.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../../../shared/widgets/empty_view.dart';
import '../../medicines/providers/medicine_provider.dart';
import '../../medicines/screens/medicines_screen.dart';
import '../../purchases/screens/purchases_screen.dart';
import '../../reports/screens/reports_screen.dart';
import '../../sales/screens/sales_screen.dart';
import '../../settings/screens/settings_screen.dart';
import '../providers/dashboard_provider.dart';
import 'dashboard_view.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const String _homeId = 'home';
  static const String _medicinesId = 'medicines';
  static const String _purchasesId = 'purchases';
  static const String _salesId = 'sales';
  static const String _reportsId = 'reports';
  static const String _settingsId = 'settings';

  static const List<SidebarItem> _items = [
    SidebarItem(
      id: _homeId,
      label: AppStrings.home,
      icon: Icons.grid_view_rounded,
    ),
    SidebarItem(
      id: _medicinesId,
      label: AppStrings.medicines,
      icon: Icons.medication_outlined,
    ),
    SidebarItem(
      id: _salesId,
      label: AppStrings.sales,
      icon: Icons.point_of_sale_rounded,
    ),
    SidebarItem(
      id: _purchasesId,
      label: AppStrings.purchases,
      icon: Icons.inventory_2_outlined,
    ),
    SidebarItem(
      id: 'parties',
      label: AppStrings.parties,
      icon: Icons.groups_outlined,
    ),
    SidebarItem(
      id: _reportsId,
      label: AppStrings.reports,
      icon: Icons.bar_chart_rounded,
    ),
  ];

  static const List<SidebarItem> _bottomItems = [
    SidebarItem(
      id: _settingsId,
      label: AppStrings.settings,
      icon: Icons.settings_outlined,
    ),
  ];

  String _selected = _homeId;

  void _select(String id) {
    ref.read(medicineSearchProvider.notifier).update('');
    if (id == _homeId) ref.invalidate(dashboardProvider);
    setState(() => _selected = id);
  }

  void _onSearch(String query) {
    ref.read(medicineSearchProvider.notifier).update(query);
    if (query.trim().isNotEmpty && _selected != _medicinesId) {
      setState(() => _selected = _medicinesId);
    }
  }

  Widget _page() {
    return switch (_selected) {
      _homeId => DashboardView(onViewAll: () => _select(_reportsId)),
      _medicinesId => const MedicinesScreen(),
      _purchasesId => const PurchasesScreen(),
      _salesId => const SalesScreen(),
      _reportsId => const ReportsScreen(),
      _settingsId => const SettingsScreen(),
      _ => const EmptyView(message: AppStrings.comingSoon),
    };
  }

  @override
  Widget build(BuildContext context) {
    return DesktopShell(
      sidebar: AppSidebar(
        items: _items,
        bottomItems: _bottomItems,
        selectedId: _selected,
        onSelected: _select,
      ),
      topBar: _selected != _homeId
          ? null
          : AppTopBar(
              hintText: AppStrings.searchMedicine,
              newSaleLabel: AppStrings.newSale,
              alertCount: ref.watch(dashboardProvider).value?.alertCount ?? 0,
              onSearchChanged: _onSearch,
              onNewSale: () => _select(_salesId),
              onAlerts: () {},
            ),
      child: AnimatedSwitcher(
        duration: AppMotion.normal,
        switchInCurve: AppMotion.enter,
        switchOutCurve: AppMotion.standard,
        layoutBuilder: (current, previous) =>
            Stack(fit: StackFit.expand, children: [...previous, ?current]),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.02),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: ValueKey(_selected), child: _page()),
      ),
    );
  }
}

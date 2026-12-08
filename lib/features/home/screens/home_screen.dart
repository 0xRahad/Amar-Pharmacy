import 'package:material_ui/material_ui.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/layouts/desktop_shell.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/app_sidebar.dart';
import '../../../shared/widgets/fade_slide_in.dart';
import '../../../shared/widgets/metric_card.dart';
import '../../../shared/widgets/status_badge.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _items = [
    SidebarItem(
      id: 'dashboard',
      label: AppStrings.dashboard,
      icon: Icons.dashboard_rounded,
    ),
    SidebarItem(
      id: 'inventory',
      label: AppStrings.inventory,
      icon: Icons.inventory_2_rounded,
    ),
    SidebarItem(
      id: 'sales',
      label: AppStrings.sales,
      icon: Icons.point_of_sale_rounded,
    ),
    SidebarItem(
      id: 'purchases',
      label: AppStrings.purchases,
      icon: Icons.shopping_cart_rounded,
    ),
    SidebarItem(
      id: 'customers',
      label: AppStrings.customers,
      icon: Icons.people_alt_rounded,
    ),
    SidebarItem(
      id: 'suppliers',
      label: AppStrings.suppliers,
      icon: Icons.local_shipping_rounded,
    ),
    SidebarItem(
      id: 'reports',
      label: AppStrings.reports,
      icon: Icons.bar_chart_rounded,
    ),
    SidebarItem(
      id: 'settings',
      label: AppStrings.settings,
      icon: Icons.settings_rounded,
    ),
  ];

  String _selectedId = 'dashboard';

  String get _title {
    return _items.firstWhere((item) => item.id == _selectedId).label;
  }

  @override
  Widget build(BuildContext context) {
    return DesktopShell(
      items: _items,
      selectedId: _selectedId,
      onSelected: (id) => setState(() => _selectedId = id),
      title: _title,
      actions: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.circle,
                size: 10,
                color: AppColors.success,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                AppStrings.online,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        ElevatedButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('New sale'),
        ),
      ],
      sidebarFooter: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.forest.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.accent,
              child: Text(
                'A',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                    ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                'Pharmacy Admin',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.textOnDark,
                    ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      child: _selectedId == 'dashboard'
          ? const _DashboardBody()
          : _PlaceholderBody(title: _title),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 1100;
              final cards = [
                const MetricCard(
                  label: "Today's sales",
                  value: '৳ 48,250',
                  icon: Icons.payments_rounded,
                  delta: '+12% vs yesterday',
                  delay: Duration(milliseconds: 40),
                ),
                const MetricCard(
                  label: 'Low stock',
                  value: '14',
                  icon: Icons.warning_amber_rounded,
                  delta: '3 critical',
                  delay: Duration(milliseconds: 100),
                ),
                const MetricCard(
                  label: 'Customers',
                  value: '1,284',
                  icon: Icons.groups_rounded,
                  delta: '+28 this week',
                  delay: Duration(milliseconds: 160),
                ),
                const MetricCard(
                  label: 'Pending sync',
                  value: '7',
                  icon: Icons.cloud_sync_rounded,
                  delay: Duration(milliseconds: 220),
                ),
              ];

              if (wide) {
                return Row(
                  children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      Expanded(child: cards[i]),
                      if (i != cards.length - 1)
                        const SizedBox(width: AppSpacing.sectionGap),
                    ],
                  ],
                );
              }

              return Wrap(
                spacing: AppSpacing.sectionGap,
                runSpacing: AppSpacing.sectionGap,
                children: cards
                    .map(
                      (card) => SizedBox(
                        width: (constraints.maxWidth - AppSpacing.sectionGap) /
                            2,
                        child: card,
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sectionGap),
          FadeSlideIn(
            delay: const Duration(milliseconds: 260),
            child: AppDataTable(
              title: 'Recent inventory activity',
              columns: const [
                AppTableColumn(label: 'Medicine', flex: 3),
                AppTableColumn(label: 'SKU', flex: 2),
                AppTableColumn(label: 'Stock', flex: 1),
                AppTableColumn(label: 'Updated', flex: 2),
              ],
              rows: [
                AppTableRowData(
                  cells: const ['Napa Extra 500mg', 'MED-1024', '240', '2m ago'],
                  status: 'In stock',
                  statusTone: StatusBadgeTone.success,
                  actions: [
                    AppTableAction(
                      icon: Icons.visibility_outlined,
                      tooltip: 'View',
                      onPressed: () {},
                    ),
                    AppTableAction(
                      icon: Icons.edit_outlined,
                      tooltip: AppStrings.edit,
                      onPressed: () {},
                    ),
                  ],
                ),
                AppTableRowData(
                  cells: const [
                    'Seclo 20mg Capsule',
                    'MED-0881',
                    '18',
                    '15m ago',
                  ],
                  status: 'Low',
                  statusTone: StatusBadgeTone.warning,
                  actions: [
                    AppTableAction(
                      icon: Icons.visibility_outlined,
                      tooltip: 'View',
                      onPressed: () {},
                    ),
                    AppTableAction(
                      icon: Icons.edit_outlined,
                      tooltip: AppStrings.edit,
                      onPressed: () {},
                    ),
                  ],
                ),
                AppTableRowData(
                  cells: const [
                    'Azithrocin 500mg',
                    'MED-0455',
                    '0',
                    '1h ago',
                  ],
                  status: 'Out',
                  statusTone: StatusBadgeTone.error,
                  actions: [
                    AppTableAction(
                      icon: Icons.visibility_outlined,
                      tooltip: 'View',
                      onPressed: () {},
                    ),
                    AppTableAction(
                      icon: Icons.edit_outlined,
                      tooltip: AppStrings.edit,
                      onPressed: () {},
                    ),
                  ],
                ),
                AppTableRowData(
                  cells: const [
                    'Monas 10mg Tablet',
                    'MED-2210',
                    '96',
                    'Today',
                  ],
                  status: 'Synced',
                  statusTone: StatusBadgeTone.accent,
                  actions: [
                    AppTableAction(
                      icon: Icons.visibility_outlined,
                      tooltip: 'View',
                      onPressed: () {},
                    ),
                    AppTableAction(
                      icon: Icons.edit_outlined,
                      tooltip: AppStrings.edit,
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderBody extends StatelessWidget {
  const _PlaceholderBody({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '$title coming soon',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
      ),
    );
  }
}

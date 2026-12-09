import 'package:material_ui/material_ui.dart';

import '../../../core/strings/app_strings.dart';
import '../../../shared/widgets/alert_list.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/sales_chart.dart';
import '../../../shared/widgets/status_badge.dart';

class DummyHomeData {
  DummyHomeData._();

  static const String currency = '৳';

  static const String todaysSales = '$currency 48,250';
  static const String todaysProfit = '$currency 9,640';
  static const String totalDue = '$currency 1,26,400';

  static const String salesTrend = '12.4%';
  static const String profitTrend = '8.1%';
  static const String dueTrend = '3.2%';

  static const List<ChartBarData> monthlySales = [
    ChartBarData(label: 'Jan', value: 12400),
    ChartBarData(label: 'Feb', value: 16800),
    ChartBarData(label: 'Mar', value: 11200),
    ChartBarData(label: 'Apr', value: 14300),
    ChartBarData(label: 'May', value: 19700),
    ChartBarData(label: 'Jun', value: 17200),
    ChartBarData(label: 'Jul', value: 22400),
    ChartBarData(label: 'Aug', value: 15900),
    ChartBarData(label: 'Sep', value: 13100),
    ChartBarData(label: 'Oct', value: 18600),
    ChartBarData(label: 'Nov', value: 16200),
    ChartBarData(label: 'Dec', value: 14800),
  ];

  static const List<AlertListItem> expiring = [
    AlertListItem(
      title: 'Napa Extend 665mg',
      subtitle: 'Batch NX-2231 · 120 strips',
      badge: '12 days',
      tone: StatusBadgeTone.error,
    ),
    AlertListItem(
      title: 'Seclo 20mg',
      subtitle: 'Batch SC-1180 · 64 strips',
      badge: '25 days',
      tone: StatusBadgeTone.warning,
    ),
    AlertListItem(
      title: 'Ace Syrup 100ml',
      subtitle: 'Batch AS-0904 · 18 bottles',
      badge: '38 days',
      tone: StatusBadgeTone.warning,
    ),
    AlertListItem(
      title: 'Monas 10mg',
      subtitle: 'Batch MN-7712 · 40 strips',
      badge: '52 days',
      tone: StatusBadgeTone.info,
    ),
  ];

  static const List<AlertListItem> lowStock = [
    AlertListItem(
      title: 'Amdocal Plus 5mg',
      subtitle: 'Reorder level 50',
      badge: '8 left',
      tone: StatusBadgeTone.error,
    ),
    AlertListItem(
      title: 'Fexo 120mg',
      subtitle: 'Reorder level 40',
      badge: '14 left',
      tone: StatusBadgeTone.warning,
    ),
    AlertListItem(
      title: 'Orsaline-N',
      subtitle: 'Reorder level 100',
      badge: '22 left',
      tone: StatusBadgeTone.warning,
    ),
    AlertListItem(
      title: 'Entacyd Plus',
      subtitle: 'Reorder level 60',
      badge: '31 left',
      tone: StatusBadgeTone.info,
    ),
  ];

  static List<AppTableRowData> recentSales(VoidCallback onView) {
    AppTableRowData row(
      String invoice,
      String customer,
      String total,
      String status,
      StatusBadgeTone tone,
    ) {
      return AppTableRowData(
        cells: [invoice, customer, total],
        status: status,
        statusTone: tone,
        actions: [
          AppTableAction(
            icon: Icons.visibility_outlined,
            tooltip: AppStrings.view,
            onPressed: onView,
          ),
        ],
      );
    }

    return [
      row(
        '#INV-1042',
        'রহিম উদ্দিন',
        '$currency 1,250',
        AppStrings.paid,
        StatusBadgeTone.success,
      ),
      row(
        '#INV-1041',
        'Nusrat Jahan',
        '$currency 3,480',
        AppStrings.due,
        StatusBadgeTone.error,
      ),
      row(
        '#INV-1040',
        'করিম ফার্মেসি',
        '$currency 8,920',
        AppStrings.partial,
        StatusBadgeTone.warning,
      ),
      row(
        '#INV-1039',
        'Walk-in customer',
        '$currency 460',
        AppStrings.paid,
        StatusBadgeTone.success,
      ),
      row(
        '#INV-1038',
        'সালমা বেগম',
        '$currency 2,175',
        AppStrings.paid,
        StatusBadgeTone.success,
      ),
    ];
  }
}

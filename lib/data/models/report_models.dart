import '../local/app_database.dart';

class SalesTotals {
  const SalesTotals({this.sales = 0, this.profit = 0, this.count = 0});

  final int sales;
  final int profit;
  final int count;
}

class ExpiringBatch {
  const ExpiringBatch({
    required this.medicineName,
    required this.batchNumber,
    required this.unit,
    required this.quantity,
    required this.expiryDate,
  });

  final String medicineName;
  final String batchNumber;
  final String unit;
  final int quantity;
  final DateTime expiryDate;
}

class StockItem {
  const StockItem({
    required this.medicineName,
    required this.unit,
    required this.stock,
    this.value = 0,
  });

  final String medicineName;
  final String unit;
  final int stock;
  final int value;
}

class PartyDue {
  const PartyDue({
    required this.name,
    required this.type,
    required this.due,
    this.phone,
  });

  final String name;
  final PartyType type;
  final int due;
  final String? phone;
}

class RecentSale {
  const RecentSale({
    required this.invoiceNumber,
    required this.soldAt,
    required this.total,
    required this.paid,
    this.customerName,
  });

  final String invoiceNumber;
  final DateTime soldAt;
  final String? customerName;
  final int total;
  final int paid;
}

class DashboardData {
  const DashboardData({
    required this.today,
    required this.yesterday,
    required this.receivable,
    required this.monthlySales,
    required this.expiring,
    required this.lowStock,
    required this.recentSales,
  });

  final SalesTotals today;
  final SalesTotals yesterday;
  final int receivable;
  final List<int> monthlySales;
  final List<ExpiringBatch> expiring;
  final List<StockItem> lowStock;
  final List<RecentSale> recentSales;

  int get alertCount => expiring.length + lowStock.length;
}

enum ReportPeriod { today, week, month, year }

class ReportSummary {
  const ReportSummary({
    required this.sales,
    required this.purchases,
    required this.purchaseCount,
  });

  final SalesTotals sales;
  final int purchases;
  final int purchaseCount;
}

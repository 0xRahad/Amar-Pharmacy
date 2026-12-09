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

class LowStockItem {
  const LowStockItem({
    required this.medicineName,
    required this.unit,
    required this.stock,
  });

  final String medicineName;
  final String unit;
  final int stock;
}

class RecentSale {
  const RecentSale({
    required this.invoiceNumber,
    required this.total,
    required this.paid,
    this.customerName,
  });

  final String invoiceNumber;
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
  final List<LowStockItem> lowStock;
  final List<RecentSale> recentSales;

  int get alertCount => expiring.length + lowStock.length;
}

import 'package:drift/drift.dart' hide Batch;

import '../local/app_database.dart';
import '../models/purchase_models.dart';
import '../models/report_models.dart';
import 'settings_repository.dart';

class ReportRepository {
  ReportRepository(this._db) : _settings = SettingsRepository(_db);

  final AppDatabase _db;
  final SettingsRepository _settings;

  DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);

  Future<SalesTotals> salesTotals(DateTime from, DateTime to) async {
    final sales =
        await (_db.select(_db.sales)..where(
              (t) =>
                  t.soldAt.isBiggerOrEqualValue(from) &
                  t.soldAt.isSmallerThanValue(to),
            ))
            .get();
    if (sales.isEmpty) return const SalesTotals();

    final rows = await (_db.select(_db.saleItems).join([
      innerJoin(_db.batches, _db.batches.id.equalsExp(_db.saleItems.batchId)),
      innerJoin(
        _db.medicines,
        _db.medicines.id.equalsExp(_db.saleItems.medicineId),
      ),
    ])..where(_db.saleItems.saleId.isIn(sales.map((s) => s.id)))).get();

    var margin = 0.0;
    for (final row in rows) {
      final item = row.readTable(_db.saleItems);
      final batch = row.readTable(_db.batches);
      final perUnit = row.readTable(_db.medicines).piecesPerUnit ?? 1;
      final cost = item.isLoose
          ? batch.purchasePrice * item.quantity / perUnit
          : (batch.purchasePrice * item.quantity).toDouble();
      margin += item.salePrice * item.quantity - cost;
    }
    final discount = sales.fold<int>(0, (sum, s) => sum + s.discount);

    return SalesTotals(
      sales: sales.fold<int>(0, (sum, s) => sum + s.totalAmount),
      profit: margin.round() - discount,
      count: sales.length,
    );
  }

  Future<List<int>> monthlySales(int year) async {
    final sales =
        await (_db.select(_db.sales)..where(
              (t) =>
                  t.soldAt.isBiggerOrEqualValue(DateTime(year)) &
                  t.soldAt.isSmallerThanValue(DateTime(year + 1)),
            ))
            .get();
    final months = List<int>.filled(12, 0);
    for (final sale in sales) {
      months[sale.soldAt.month - 1] += sale.totalAmount;
    }
    return months;
  }

  Future<int> receivable() async {
    final total = _db.parties.dueAmount.sum();
    final row =
        await (_db.selectOnly(_db.parties)
              ..addColumns([total])
              ..where(_db.parties.type.equalsValue(PartyType.customer)))
            .getSingle();
    return row.read(total) ?? 0;
  }

  Future<List<ExpiringBatch>> expiring({int? limit}) async {
    final days = (await _settings.load()).expiryWarningDays;
    final until = _day(DateTime.now()).add(Duration(days: days));
    final query =
        _db.select(_db.batches).join([
            innerJoin(
              _db.medicines,
              _db.medicines.id.equalsExp(_db.batches.medicineId),
            ),
          ])
          ..where(
            _db.batches.quantity.isBiggerThanValue(0) &
                _db.batches.expiryDate.isNotNull() &
                _db.batches.expiryDate.isSmallerOrEqualValue(until),
          )
          ..orderBy([OrderingTerm.asc(_db.batches.expiryDate)]);
    if (limit != null) query.limit(limit);

    return [
      for (final row in await query.get())
        ExpiringBatch(
          medicineName: row.readTable(_db.medicines).name,
          unit: row.readTable(_db.medicines).unit,
          batchNumber: row.readTable(_db.batches).batchNumber,
          quantity: row.readTable(_db.batches).quantity,
          expiryDate: row.readTable(_db.batches).expiryDate!,
        ),
    ];
  }

  Future<List<StockItem>> lowStock({
    bool all = false,
    int? limit,
    bool byName = false,
  }) async {
    final threshold = (await _settings.load()).lowStockThreshold;
    final stock = _db.batches.quantity.sum();
    final value = (_db.batches.quantity * _db.batches.purchasePrice).sum();
    final query =
        _db.select(_db.medicines).join([
            leftOuterJoin(
              _db.batches,
              _db.batches.medicineId.equalsExp(_db.medicines.id),
            ),
          ])
          ..addColumns([stock, value])
          ..groupBy(
            [_db.medicines.id],
            having: all
                ? null
                : stock.isSmallerOrEqualValue(threshold) | stock.isNull(),
          )
          ..orderBy([
            if (!byName) OrderingTerm.asc(stock),
            OrderingTerm.asc(_db.medicines.name),
          ]);
    if (limit != null) query.limit(limit);

    return [
      for (final row in await query.get())
        StockItem(
          medicineName: row.readTable(_db.medicines).name,
          unit: row.readTable(_db.medicines).unit,
          stock: row.read(stock) ?? 0,
          value: row.read(value) ?? 0,
        ),
    ];
  }

  Future<List<RecentSale>> recentSales({
    int? limit,
    DateTime? from,
    DateTime? to,
  }) async {
    final query =
        _db.select(_db.sales).join([
          leftOuterJoin(
            _db.parties,
            _db.parties.id.equalsExp(_db.sales.partyId),
          ),
        ])..orderBy([
          OrderingTerm.desc(_db.sales.soldAt),
          OrderingTerm.desc(_db.sales.id),
        ]);
    if (limit != null) query.limit(limit);
    if (from != null && to != null) {
      query.where(
        _db.sales.soldAt.isBiggerOrEqualValue(from) &
            _db.sales.soldAt.isSmallerThanValue(to),
      );
    }

    return [
      for (final row in await query.get())
        RecentSale(
          invoiceNumber: row.readTable(_db.sales).invoiceNumber,
          soldAt: row.readTable(_db.sales).soldAt,
          customerName: row.readTableOrNull(_db.parties)?.name,
          total: row.readTable(_db.sales).totalAmount,
          paid: row.readTable(_db.sales).paidAmount,
        ),
    ];
  }

  (DateTime, DateTime) range(ReportPeriod period) {
    final today = _day(DateTime.now());
    return switch (period) {
      ReportPeriod.today => (today, today.add(const Duration(days: 1))),
      ReportPeriod.week => (
        today.subtract(const Duration(days: 6)),
        today.add(const Duration(days: 1)),
      ),
      ReportPeriod.month => (
        DateTime(today.year, today.month),
        DateTime(today.year, today.month + 1),
      ),
      ReportPeriod.year => (DateTime(today.year), DateTime(today.year + 1)),
    };
  }

  Future<List<PurchaseSummary>> purchases(DateTime from, DateTime to) async {
    final query =
        _db.select(_db.purchases).join([
            leftOuterJoin(
              _db.parties,
              _db.parties.id.equalsExp(_db.purchases.partyId),
            ),
          ])
          ..where(
            _db.purchases.purchasedAt.isBiggerOrEqualValue(from) &
                _db.purchases.purchasedAt.isSmallerThanValue(to),
          )
          ..orderBy([
            OrderingTerm.desc(_db.purchases.purchasedAt),
            OrderingTerm.desc(_db.purchases.id),
          ]);
    return [
      for (final row in await query.get())
        PurchaseSummary(
          purchase: row.readTable(_db.purchases),
          supplierName: row.readTableOrNull(_db.parties)?.name,
        ),
    ];
  }

  Future<ReportSummary> summary(ReportPeriod period) async {
    final (from, to) = range(period);
    final sales = await salesTotals(from, to);
    final purchases = await this.purchases(from, to);
    return ReportSummary(
      sales: sales,
      purchases: purchases.fold(0, (sum, p) => sum + p.purchase.totalAmount),
      purchaseCount: purchases.length,
    );
  }

  Future<List<PartyDue>> dues() async {
    final parties =
        await (_db.select(_db.parties)
              ..where((t) => t.dueAmount.isBiggerThanValue(0))
              ..orderBy([(t) => OrderingTerm.desc(t.dueAmount)]))
            .get();
    return [
      for (final party in parties)
        PartyDue(
          name: party.name,
          type: party.type,
          due: party.dueAmount,
          phone: party.phone,
        ),
    ];
  }

  Future<DashboardData> dashboard() async {
    final today = _day(DateTime.now());
    final tomorrow = today.add(const Duration(days: 1));
    final yesterday = today.subtract(const Duration(days: 1));

    final results = await Future.wait<Object>([
      salesTotals(today, tomorrow),
      salesTotals(yesterday, today),
      receivable(),
      monthlySales(today.year),
      expiring(limit: 5),
      lowStock(limit: 5),
      recentSales(limit: 5),
    ]);

    return DashboardData(
      today: results[0] as SalesTotals,
      yesterday: results[1] as SalesTotals,
      receivable: results[2] as int,
      monthlySales: results[3] as List<int>,
      expiring: results[4] as List<ExpiringBatch>,
      lowStock: results[5] as List<StockItem>,
      recentSales: results[6] as List<RecentSale>,
    );
  }
}

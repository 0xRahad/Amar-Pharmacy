import 'dart:convert';
import 'dart:isolate';

import 'package:drift/drift.dart' hide Batch;

import '../local/app_database.dart';
import '../remote/supabase_service.dart';

enum RestoreResult { restored, noBackup, versionMismatch }

class SyncRepository {
  SyncRepository(this._db);

  static const String _table = 'pharmacy_backups';

  final AppDatabase _db;

  Future<Map<String, dynamic>> snapshot() async {
    List<Map<String, dynamic>> rows<T extends DataClass>(List<T> items) =>
        items.map((item) => item.toJson()).toList();

    return {
      'version': _db.schemaVersion,
      'medicines': rows(await _db.select(_db.medicines).get()),
      'batches': rows(await _db.select(_db.batches).get()),
      'parties': rows(await _db.select(_db.parties).get()),
      'purchases': rows(await _db.select(_db.purchases).get()),
      'purchaseItems': rows(await _db.select(_db.purchaseItems).get()),
      'sales': rows(await _db.select(_db.sales).get()),
      'saleItems': rows(await _db.select(_db.saleItems).get()),
      'payments': rows(await _db.select(_db.payments).get()),
    };
  }

  Future<RestoreResult> restoreFrom(Map<String, dynamic> data) async {
    if (data['version'] != _db.schemaVersion) {
      return RestoreResult.versionMismatch;
    }
    List<Map<String, dynamic>> rows(String key) =>
        (data[key] as List).cast<Map<String, dynamic>>();

    await _db.transaction(() async {
      await _db.delete(_db.payments).go();
      await _db.delete(_db.saleItems).go();
      await _db.delete(_db.sales).go();
      await _db.delete(_db.purchaseItems).go();
      await _db.delete(_db.purchases).go();
      await _db.delete(_db.batches).go();
      await _db.delete(_db.medicines).go();
      await _db.delete(_db.parties).go();
      await _db.batch((batch) {
        batch.insertAll(
          _db.parties,
          rows('parties').map(Party.fromJson).toList(),
        );
        batch.insertAll(
          _db.medicines,
          rows('medicines').map(Medicine.fromJson).toList(),
        );
        batch.insertAll(
          _db.batches,
          rows('batches').map(Batch.fromJson).toList(),
        );
        batch.insertAll(
          _db.purchases,
          rows('purchases').map(Purchase.fromJson).toList(),
        );
        batch.insertAll(
          _db.purchaseItems,
          rows('purchaseItems').map(PurchaseItem.fromJson).toList(),
        );
        batch.insertAll(_db.sales, rows('sales').map(Sale.fromJson).toList());
        batch.insertAll(
          _db.saleItems,
          rows('saleItems').map(SaleItem.fromJson).toList(),
        );
        batch.insertAll(
          _db.payments,
          rows('payments').map(Payment.fromJson).toList(),
        );
      });
    });
    return RestoreResult.restored;
  }

  Future<void> upload() async {
    final user = SupabaseService.currentUser!;
    final payload = await snapshot();
    final encoded = await Isolate.run(() => jsonEncode(payload));
    await SupabaseService.client.from(_table).upsert({
      'user_id': user.id,
      'payload': encoded,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<bool> remoteExists() async {
    final user = SupabaseService.currentUser!;
    final row = await SupabaseService.client
        .from(_table)
        .select('user_id')
        .eq('user_id', user.id)
        .maybeSingle();
    return row != null;
  }

  Future<RestoreResult> restore() async {
    final user = SupabaseService.currentUser!;
    final row = await SupabaseService.client
        .from(_table)
        .select('payload')
        .eq('user_id', user.id)
        .maybeSingle();
    if (row == null) return RestoreResult.noBackup;
    final payload = row['payload'];
    final data = payload is String
        ? jsonDecode(payload) as Map<String, dynamic>
        : payload as Map<String, dynamic>;
    return restoreFrom(data);
  }
}

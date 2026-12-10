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

  Future<Map<String, dynamic>> snapshot() {
    return _db.transaction(() async {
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
        'openingDueAdjustments': rows(
          await _db.select(_db.openingDueAdjustments).get(),
        ),
        'accounts': rows(await _db.select(_db.accounts).get()),
        'accountOpeningAdjustments': rows(
          await _db.select(_db.accountOpeningAdjustments).get(),
        ),
        'ledgerEntries': rows(await _db.select(_db.ledgerEntries).get()),
        'expenseCategories': rows(
          await _db.select(_db.expenseCategories).get(),
        ),
        'expenses': rows(await _db.select(_db.expenses).get()),
      };
    });
  }

  Future<RestoreResult> restoreFrom(Map<String, dynamic> data) async {
    final version = data['version'];
    if (version is! int || version > _db.schemaVersion) {
      return RestoreResult.versionMismatch;
    }

    List<Map<String, dynamic>> rows(String key) {
      final value = data[key];
      if (value is! List) return <Map<String, dynamic>>[];
      return [for (final row in value) Map<String, dynamic>.from(row as Map)];
    }

    void fill(List<Map<String, dynamic>> items, Map<String, dynamic> defaults) {
      for (final item in items) {
        for (final entry in defaults.entries) {
          item.putIfAbsent(entry.key, () => entry.value);
        }
      }
    }

    final parties = rows('parties');
    final medicines = rows('medicines');
    final batches = rows('batches');
    final purchases = rows('purchases');
    final purchaseItems = rows('purchaseItems');
    final sales = rows('sales');
    final saleItems = rows('saleItems');
    final payments = rows('payments');
    final openingAdjustments = rows('openingDueAdjustments');
    final accounts = rows('accounts');
    final accountOpeningAdjustments = rows('accountOpeningAdjustments');
    final ledgerEntries = rows('ledgerEntries');
    final expenseCategories = rows('expenseCategories');
    final expenses = rows('expenses');

    fill(medicines, {
      'genericName': null,
      'company': null,
      'category': null,
      'piecesPerUnit': null,
    });
    fill(batches, {'expiryDate': null, 'looseQuantity': 0});
    fill(parties, {
      'phone': null,
      'address': null,
      'dueAmount': 0,
      'openingDue': 0,
      'contactName': null,
      'contactPhone': null,
    });
    fill(purchases, {
      'partyId': null,
      'invoiceNumber': null,
      'paidAmount': 0,
      'dueDate': null,
      'note': null,
    });
    fill(sales, {'partyId': null, 'paidAmount': 0, 'note': null});
    fill(saleItems, {'isLoose': false});
    fill(payments, {
      'saleId': null,
      'purchaseId': null,
      'accountId': null,
      'method': 'cash',
      'note': null,
    });
    fill(ledgerEntries, {'reversalOfId': null});

    await _db.transaction(() async {
      await _db.delete(_db.payments).go();
      await _db.delete(_db.expenses).go();
      await _db.delete(_db.ledgerEntries).go();
      await _db.delete(_db.expenseCategories).go();
      await _db.delete(_db.accountOpeningAdjustments).go();
      await _db.delete(_db.accounts).go();
      await _db.delete(_db.saleItems).go();
      await _db.delete(_db.sales).go();
      await _db.delete(_db.purchaseItems).go();
      await _db.delete(_db.purchases).go();
      await _db.delete(_db.batches).go();
      await _db.delete(_db.medicines).go();
      await _db.delete(_db.openingDueAdjustments).go();
      await _db.delete(_db.parties).go();
      await _db.batch((batch) {
        batch.insertAll(_db.accounts, accounts.map(Account.fromJson).toList());
        batch.insertAll(
          _db.accountOpeningAdjustments,
          accountOpeningAdjustments
              .map(AccountOpeningAdjustment.fromJson)
              .toList(),
        );
        batch.insertAll(
          _db.expenseCategories,
          expenseCategories.map(ExpenseCategory.fromJson).toList(),
        );
        batch.insertAll(_db.parties, parties.map(Party.fromJson).toList());
        batch.insertAll(
          _db.medicines,
          medicines.map(Medicine.fromJson).toList(),
        );
        batch.insertAll(_db.batches, batches.map(Batch.fromJson).toList());
        batch.insertAll(
          _db.purchases,
          purchases.map(Purchase.fromJson).toList(),
        );
        batch.insertAll(
          _db.purchaseItems,
          purchaseItems.map(PurchaseItem.fromJson).toList(),
        );
        batch.insertAll(_db.sales, sales.map(Sale.fromJson).toList());
        batch.insertAll(
          _db.saleItems,
          saleItems.map(SaleItem.fromJson).toList(),
        );
        batch.insertAll(_db.payments, payments.map(Payment.fromJson).toList());
        batch.insertAll(_db.expenses, expenses.map(Expense.fromJson).toList());
        batch.insertAll(
          _db.ledgerEntries,
          ledgerEntries.map(LedgerEntry.fromJson).toList(),
        );
        batch.insertAll(
          _db.openingDueAdjustments,
          openingAdjustments.map(OpeningDueAdjustment.fromJson).toList(),
        );
      });
      if (version < AppDatabase.initialPaymentSchemaVersion) {
        await _db.backfillInitialPayments();
      }
      await _db.initializeAccountsModule();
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

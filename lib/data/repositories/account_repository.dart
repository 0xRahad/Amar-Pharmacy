import '../local/app_database.dart';
import '../remote/supabase_service.dart';

class AccountRepository {
  AccountRepository(this._db);

  final AppDatabase _db;

  Future<void> deleteAccount() async {
    if (SupabaseService.currentUser != null) {
      await SupabaseService.client.rpc('delete_own_account');
    }
    try {
      await _clearLocal();
    } finally {
      await SupabaseService.client.auth.signOut();
    }
  }

  Future<void> _clearLocal() {
    return _db.transaction(() async {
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
      await _db.delete(_db.appSettings).go();
    });
  }
}

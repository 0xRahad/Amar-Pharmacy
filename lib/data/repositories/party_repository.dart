import 'package:drift/drift.dart';

import '../local/app_database.dart';

class PartyRepository {
  PartyRepository(this._db);

  final AppDatabase _db;

  Stream<List<Party>> watchSuppliers() {
    return (_db.select(_db.parties)
          ..where((t) => t.type.equalsValue(PartyType.supplier))
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch();
  }

  Future<Party> addSupplier(String name, String? phone) {
    return _db
        .into(_db.parties)
        .insertReturning(
          PartiesCompanion.insert(
            name: name,
            type: PartyType.supplier,
            phone: Value(phone),
          ),
        );
  }
}

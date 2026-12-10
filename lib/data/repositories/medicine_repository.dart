import 'package:drift/drift.dart';

import '../../core/constants/medicine_options.dart';
import '../../core/utils/batch_number.dart';
import '../../core/utils/stock_units.dart';
import '../local/app_database.dart';
import '../models/medicine_models.dart';

class MedicineInUseException implements Exception {
  const MedicineInUseException();
}

class MedicineRepository {
  MedicineRepository(this._db);

  final AppDatabase _db;

  Stream<List<MedicineSummary>> watchSummaries(String query) {
    final totalStock = _db.batches.quantity.sum();
    final totalLoose = _db.batches.looseQuantity.sum();
    final nearestExpiry = _db.batches.expiryDate.min(
      filter: _db.batches.quantity.isBiggerThanValue(0),
    );

    final select = _db.select(_db.medicines).join([
      leftOuterJoin(
        _db.batches,
        _db.batches.medicineId.equalsExp(_db.medicines.id),
      ),
    ]);
    select.addColumns([totalStock, totalLoose, nearestExpiry]);
    select.groupBy([_db.medicines.id]);

    final term = query.trim();
    if (term.isNotEmpty) {
      final pattern = '%$term%';
      select.where(
        _db.medicines.name.like(pattern) |
            _db.medicines.genericName.like(pattern) |
            _db.medicines.company.like(pattern),
      );
    }
    select.orderBy([OrderingTerm.asc(_db.medicines.name)]);

    return select.watch().map(
      (rows) => [
        for (final row in rows)
          MedicineSummary(
            medicine: row.readTable(_db.medicines),
            totalStock: row.read(totalStock) ?? 0,
            totalLoose: row.read(totalLoose) ?? 0,
            nearestExpiry: row.read(nearestExpiry),
          ),
      ],
    );
  }

  Future<MedicineDetail?> getDetail(int id) async {
    final medicine = await (_db.select(
      _db.medicines,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (medicine == null) return null;

    final batches =
        await (_db.select(_db.batches)
              ..where((t) => t.medicineId.equals(id))
              ..orderBy([(t) => OrderingTerm.asc(t.expiryDate)]))
            .get();
    return MedicineDetail(medicine: medicine, batches: batches);
  }

  Future<int> save(MedicineInput input) {
    return _db.transaction(() async {
      final existingId = input.id;
      final int medicineId;

      if (existingId == null) {
        medicineId = await _db
            .into(_db.medicines)
            .insert(
              MedicinesCompanion.insert(
                name: input.name,
                unit: input.unit,
                genericName: Value(input.genericName),
                company: Value(input.company),
                category: Value(input.category),
                piecesPerUnit: Value(input.piecesPerUnit),
              ),
            );
      } else {
        medicineId = existingId;
        await (_db.update(
          _db.medicines,
        )..where((t) => t.id.equals(existingId))).write(
          MedicinesCompanion(
            name: Value(input.name),
            unit: Value(input.unit),
            genericName: Value(input.genericName),
            company: Value(input.company),
            category: Value(input.category),
            piecesPerUnit: Value(input.piecesPerUnit),
            updatedAt: Value(DateTime.now()),
          ),
        );

        final keep = input.batches.map((b) => b.id).whereType<int>().toList();
        await (_db.delete(_db.batches)..where(
              (t) => t.medicineId.equals(existingId) & t.id.isNotIn(keep),
            ))
            .go();
      }

      final perUnit = input.piecesPerUnit;
      final isStrip = input.unit == MedicineOptions.strip;

      final reserved = input.batches
          .map((b) => b.batchNumber.trim())
          .where((n) => n.isNotEmpty)
          .toList();

      for (final raw in input.batches) {
        var number = raw.batchNumber.trim();
        if (number.isEmpty) {
          number = await nextBatchNumber(reserved: reserved);
          reserved.add(number);
        }
        final batch = _prepared(raw, number, isStrip ? perUnit : null);
        final batchId = batch.id;
        if (batchId == null) {
          await _db
              .into(_db.batches)
              .insert(
                BatchesCompanion.insert(
                  medicineId: medicineId,
                  batchNumber: batch.batchNumber,
                  expiryDate: Value(batch.expiryDate),
                  purchasePrice: batch.purchasePrice,
                  salePrice: batch.salePrice,
                  quantity: Value(batch.quantity),
                  looseQuantity: Value(batch.looseQuantity),
                ),
              );
        } else {
          await (_db.update(
            _db.batches,
          )..where((t) => t.id.equals(batchId))).write(
            BatchesCompanion(
              batchNumber: Value(batch.batchNumber),
              expiryDate: Value(batch.expiryDate),
              purchasePrice: Value(batch.purchasePrice),
              salePrice: Value(batch.salePrice),
              quantity: Value(batch.quantity),
              looseQuantity: Value(batch.looseQuantity),
            ),
          );
        }
      }

      return medicineId;
    });
  }

  BatchInput _prepared(BatchInput batch, String number, int? perUnit) {
    final stock = perUnit == null
        ? (quantity: batch.quantity, loose: 0)
        : StockUnits.normalize(
            quantity: batch.quantity,
            loose: batch.looseQuantity,
            perUnit: perUnit,
          );
    return BatchInput(
      id: batch.id,
      batchNumber: number,
      expiryDate: batch.expiryDate,
      purchasePrice: batch.purchasePrice,
      salePrice: batch.salePrice,
      quantity: stock.quantity,
      looseQuantity: stock.loose,
    );
  }

  Future<String> nextBatchNumber({
    DateTime? on,
    Iterable<String> reserved = const [],
  }) async {
    final date = on ?? DateTime.now();
    final prefix = BatchNumber.prefix(date);
    final stored =
        await (_db.select(_db.batches)
              ..where((t) => t.batchNumber.like('$prefix%')))
            .map((row) => row.batchNumber)
            .get();

    var highest = 0;
    for (final number in [...stored, ...reserved]) {
      final sequence = BatchNumber.sequence(number, prefix);
      if (sequence != null && sequence > highest) highest = sequence;
    }
    return BatchNumber.format(date, highest + 1);
  }

  Future<List<Medicine>> search(String query) {
    final pattern = '%${query.trim()}%';
    return (_db.select(_db.medicines)
          ..where((t) => t.name.like(pattern) | t.genericName.like(pattern))
          ..orderBy([(t) => OrderingTerm.asc(t.name)])
          ..limit(8))
        .get();
  }

  Future<void> delete(int id) async {
    final saleCount = _db.saleItems.id.count();
    final sales =
        await (_db.selectOnly(_db.saleItems)
              ..addColumns([saleCount])
              ..where(_db.saleItems.medicineId.equals(id)))
            .getSingle();
    if ((sales.read(saleCount) ?? 0) > 0) {
      throw const MedicineInUseException();
    }

    final purchaseCount = _db.purchaseItems.id.count();
    final purchases =
        await (_db.selectOnly(_db.purchaseItems)
              ..addColumns([purchaseCount])
              ..where(_db.purchaseItems.medicineId.equals(id)))
            .getSingle();
    if ((purchases.read(purchaseCount) ?? 0) > 0) {
      throw const MedicineInUseException();
    }

    await (_db.delete(_db.medicines)..where((t) => t.id.equals(id))).go();
  }
}

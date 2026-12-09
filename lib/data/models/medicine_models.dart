import '../local/app_database.dart';

class MedicineSummary {
  const MedicineSummary({
    required this.medicine,
    required this.totalStock,
    required this.totalLoose,
    required this.nearestExpiry,
  });

  final Medicine medicine;
  final int totalStock;
  final int totalLoose;
  final DateTime? nearestExpiry;
}

class MedicineDetail {
  const MedicineDetail({required this.medicine, required this.batches});

  final Medicine medicine;
  final List<Batch> batches;
}

class BatchInput {
  const BatchInput({
    this.id,
    required this.batchNumber,
    required this.expiryDate,
    required this.purchasePrice,
    required this.salePrice,
    required this.quantity,
    this.looseQuantity = 0,
  });

  final int? id;
  final String batchNumber;
  final DateTime? expiryDate;
  final int purchasePrice;
  final int salePrice;
  final int quantity;
  final int looseQuantity;
}

class MedicineInput {
  const MedicineInput({
    this.id,
    required this.name,
    required this.unit,
    this.piecesPerUnit,
    this.genericName,
    this.company,
    this.category,
    this.batches = const [],
  });

  final int? id;
  final String name;
  final String? genericName;
  final String? company;
  final String? category;
  final String unit;
  final int? piecesPerUnit;
  final List<BatchInput> batches;
}

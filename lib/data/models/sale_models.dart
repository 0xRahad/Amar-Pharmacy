import '../../core/constants/medicine_options.dart';
import '../local/app_database.dart';

class SellableMedicine {
  const SellableMedicine({
    required this.medicine,
    required this.quantity,
    required this.loose,
    required this.salePrice,
    this.expiry,
  });

  final Medicine medicine;
  final int quantity;
  final int loose;
  final int salePrice;
  final DateTime? expiry;

  int? get perUnit => medicine.piecesPerUnit;

  bool get canSellLoose =>
      medicine.unit == MedicineOptions.strip && perUnit != null;

  int get pieces => quantity * (perUnit ?? 1) + loose;

  int available({required bool asPieces}) => asPieces ? pieces : quantity;
}

class SaleItemInput {
  const SaleItemInput({
    required this.medicineId,
    required this.quantity,
    required this.unitPrice,
    this.loose = false,
  });

  final int medicineId;
  final int quantity;
  final int unitPrice;
  final bool loose;
}

class SaleInput {
  const SaleInput({
    required this.soldAt,
    required this.items,
    this.partyId,
    this.discount = 0,
    this.paid,
    this.accountId,
  });

  final int? partyId;
  final DateTime soldAt;
  final int discount;
  final int? paid;
  final int? accountId;
  final List<SaleItemInput> items;
}

class InsufficientStockException implements Exception {
  const InsufficientStockException(this.medicineName);

  final String medicineName;
}

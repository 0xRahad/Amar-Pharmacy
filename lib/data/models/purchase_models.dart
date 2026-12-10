import '../local/app_database.dart';

class PurchaseSummary {
  const PurchaseSummary({required this.purchase, this.supplierName});

  final Purchase purchase;
  final String? supplierName;

  int get due => purchase.totalAmount - purchase.paidAmount;
}

class PurchaseItemInput {
  const PurchaseItemInput({
    required this.medicineId,
    required this.batchNumber,
    required this.purchasePrice,
    required this.salePrice,
    required this.quantity,
    this.expiryDate,
  });

  final int medicineId;
  final String batchNumber;
  final DateTime? expiryDate;
  final int purchasePrice;
  final int salePrice;
  final int quantity;
}

class PurchaseInput {
  const PurchaseInput({
    required this.purchasedAt,
    required this.items,
    this.partyId,
    this.paid,
    this.dueDate,
    this.invoiceNumber,
    this.accountId,
  });

  final int? partyId;
  final DateTime purchasedAt;
  final int? paid;
  final DateTime? dueDate;
  final String? invoiceNumber;
  final int? accountId;
  final List<PurchaseItemInput> items;
}

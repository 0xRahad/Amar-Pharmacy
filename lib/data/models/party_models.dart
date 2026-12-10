import '../local/app_database.dart';

class PartySummary {
  const PartySummary({
    required this.party,
    this.totalPurchases = 0,
    this.totalPaid = 0,
  });

  final Party party;
  final int totalPurchases;
  final int totalPaid;

  int get due => party.dueAmount;
}

class PartySale {
  const PartySale({required this.sale});

  final Sale sale;

  int get due => sale.totalAmount - sale.paidAmount;
}

class PartyPurchase {
  const PartyPurchase({required this.purchase});

  final Purchase purchase;

  int get due => purchase.totalAmount - purchase.paidAmount;
}

class PartyPaymentRecord {
  const PartyPaymentRecord({
    required this.payment,
    this.reference,
    this.accountName,
  });

  final Payment payment;
  final String? reference;
  final String? accountName;
}

class PartyDetail {
  const PartyDetail({
    required this.party,
    required this.sales,
    required this.purchases,
    required this.payments,
    required this.openingAdjustments,
  });

  final Party party;
  final List<PartySale> sales;
  final List<PartyPurchase> purchases;
  final List<PartyPaymentRecord> payments;
  final List<OpeningDueAdjustment> openingAdjustments;

  int get totalPurchases => party.type == PartyType.customer
      ? sales.fold<int>(0, (sum, item) => sum + item.sale.totalAmount)
      : purchases.fold<int>(0, (sum, item) => sum + item.purchase.totalAmount);

  int get totalPaid => party.type == PartyType.customer
      ? sales.fold<int>(0, (sum, item) => sum + item.sale.paidAmount)
      : purchases.fold<int>(0, (sum, item) => sum + item.purchase.paidAmount);
}

class PartyPaymentInput {
  const PartyPaymentInput({
    required this.partyId,
    required this.amount,
    required this.paidAt,
    this.note,
    this.purchaseId,
    this.accountId,
  });

  final int partyId;
  final int amount;
  final DateTime paidAt;
  final String? note;
  final int? purchaseId;
  final int? accountId;
}

class PartyInUseException implements Exception {
  const PartyInUseException();
}

class InvalidPaymentException implements Exception {
  const InvalidPaymentException();
}

class OverpaymentException implements Exception {
  const OverpaymentException();
}

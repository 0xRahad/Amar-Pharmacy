import '../../../core/strings/app_strings.dart';
import '../../../data/local/app_database.dart';

String ledgerTypeLabel(LedgerType type) {
  return switch (type) {
    LedgerType.sale => AppStrings.salePayment,
    LedgerType.purchase => AppStrings.purchasePayment,
    LedgerType.customerPayment => AppStrings.customerPayment,
    LedgerType.supplierPayment => AppStrings.supplierPayment,
    LedgerType.expense => AppStrings.expense,
    LedgerType.deposit => AppStrings.ownerDeposit,
    LedgerType.withdrawal => AppStrings.ownerWithdrawal,
    LedgerType.transfer => AppStrings.transfer,
  };
}

import 'package:drift/drift.dart';

enum PartyType { customer, supplier }

enum PaymentDirection { received, paid }

enum AccountKind { cash, bkash, nagad, bank }

enum LedgerDirection { moneyIn, moneyOut }

enum LedgerType {
  sale,
  purchase,
  customerPayment,
  supplierPayment,
  expense,
  deposit,
  withdrawal,
  transfer,
}

enum ExpenseStatus { active, cancelled }

@DataClassName('Medicine')
@TableIndex(name: 'medicines_name_idx', columns: {#name})
class Medicines extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  TextColumn get genericName => text().nullable()();
  TextColumn get company => text().nullable()();
  TextColumn get category => text().nullable()();
  TextColumn get unit => text()();
  IntColumn get piecesPerUnit => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Batch')
@TableIndex(name: 'batches_expiry_idx', columns: {#expiryDate})
@TableIndex(name: 'batches_medicine_idx', columns: {#medicineId})
class Batches extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get medicineId =>
      integer().references(Medicines, #id, onDelete: KeyAction.cascade)();
  TextColumn get batchNumber => text().withLength(min: 1, max: 100)();
  DateTimeColumn get expiryDate => dateTime().nullable()();
  IntColumn get purchasePrice => integer()();
  IntColumn get salePrice => integer()();
  IntColumn get quantity => integer().withDefault(const Constant(0))();
  IntColumn get looseQuantity => integer().withDefault(const Constant(0))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {medicineId, batchNumber},
  ];
}

@DataClassName('SettingEntry')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DataClassName('Party')
@TableIndex(name: 'parties_type_idx', columns: {#type})
@TableIndex(name: 'parties_due_idx', columns: {#dueAmount})
class Parties extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  TextColumn get phone => text().nullable()();
  TextColumn get address => text().nullable()();
  IntColumn get type => intEnum<PartyType>()();
  IntColumn get dueAmount => integer().withDefault(const Constant(0))();
  IntColumn get openingDue => integer().withDefault(const Constant(0))();
  TextColumn get contactName => text().nullable()();
  TextColumn get contactPhone => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('OpeningDueAdjustment')
@TableIndex(name: 'opening_due_adjustments_party_idx', columns: {#partyId})
class OpeningDueAdjustments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get partyId =>
      integer().references(Parties, #id, onDelete: KeyAction.cascade)();
  IntColumn get previousAmount => integer()();
  IntColumn get newAmount => integer()();
  IntColumn get delta => integer()();
  DateTimeColumn get adjustedAt => dateTime()();
}

@DataClassName('Account')
class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get kind => intEnum<AccountKind>()();
  TextColumn get name => text()();
  IntColumn get openingBalance => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {kind},
    {name},
  ];
}

@DataClassName('AccountOpeningAdjustment')
@TableIndex(
  name: 'account_opening_adjustments_account_idx',
  columns: {#accountId},
)
class AccountOpeningAdjustments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get accountId =>
      integer().references(Accounts, #id, onDelete: KeyAction.cascade)();
  IntColumn get previousAmount => integer()();
  IntColumn get newAmount => integer()();
  IntColumn get delta => integer()();
  DateTimeColumn get adjustedAt => dateTime()();
}

@DataClassName('LedgerEntry')
@TableIndex(name: 'ledger_entries_account_idx', columns: {#accountId})
@TableIndex(name: 'ledger_entries_date_idx', columns: {#occurredAt})
@TableIndex(name: 'ledger_entries_type_idx', columns: {#type})
@TableIndex(name: 'ledger_entries_reversal_idx', columns: {#reversalOfId})
class LedgerEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get accountId => integer().references(Accounts, #id)();
  IntColumn get direction => intEnum<LedgerDirection>()();
  IntColumn get amount => integer()();
  IntColumn get type => intEnum<LedgerType>()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get description => text()();
  TextColumn get reference => text().nullable()();
  TextColumn get transferGroup => text().nullable()();
  IntColumn get reversalOfId => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('ExpenseCategory')
class ExpenseCategories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {name},
  ];
}

@DataClassName('Expense')
@TableIndex(name: 'expenses_date_idx', columns: {#spentAt})
@TableIndex(name: 'expenses_category_idx', columns: {#categoryId})
@TableIndex(name: 'expenses_account_idx', columns: {#accountId})
class Expenses extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().references(ExpenseCategories, #id)();
  IntColumn get accountId => integer().references(Accounts, #id)();
  IntColumn get amount => integer()();
  DateTimeColumn get spentAt => dateTime()();
  TextColumn get note => text().nullable()();
  IntColumn get status =>
      intEnum<ExpenseStatus>().withDefault(const Constant(0))();
  DateTimeColumn get cancelledAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Purchase')
@TableIndex(name: 'purchases_date_idx', columns: {#purchasedAt})
@TableIndex(name: 'purchases_party_idx', columns: {#partyId})
class Purchases extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get partyId => integer().nullable().references(Parties, #id)();
  TextColumn get invoiceNumber => text().nullable()();
  DateTimeColumn get purchasedAt => dateTime()();
  IntColumn get totalAmount => integer().withDefault(const Constant(0))();
  IntColumn get paidAmount => integer().withDefault(const Constant(0))();
  DateTimeColumn get dueDate => dateTime().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('PurchaseItem')
@TableIndex(name: 'purchase_items_purchase_idx', columns: {#purchaseId})
class PurchaseItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get purchaseId =>
      integer().references(Purchases, #id, onDelete: KeyAction.cascade)();
  IntColumn get medicineId => integer().references(Medicines, #id)();
  IntColumn get batchId => integer().nullable().references(Batches, #id)();
  IntColumn get quantity => integer()();
  IntColumn get purchasePrice => integer()();
}

@DataClassName('Sale')
@TableIndex(name: 'sales_date_idx', columns: {#soldAt})
@TableIndex(name: 'sales_party_idx', columns: {#partyId})
class Sales extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get partyId => integer().nullable().references(Parties, #id)();
  TextColumn get invoiceNumber => text().unique()();
  DateTimeColumn get soldAt => dateTime()();
  IntColumn get subtotal => integer().withDefault(const Constant(0))();
  IntColumn get discount => integer().withDefault(const Constant(0))();
  IntColumn get totalAmount => integer().withDefault(const Constant(0))();
  IntColumn get paidAmount => integer().withDefault(const Constant(0))();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('SaleItem')
@TableIndex(name: 'sale_items_sale_idx', columns: {#saleId})
class SaleItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId =>
      integer().references(Sales, #id, onDelete: KeyAction.cascade)();
  IntColumn get medicineId => integer().references(Medicines, #id)();
  IntColumn get batchId => integer().references(Batches, #id)();
  IntColumn get quantity => integer()();
  IntColumn get salePrice => integer()();
  BoolColumn get isLoose => boolean().withDefault(const Constant(false))();
}

@DataClassName('Payment')
@TableIndex(name: 'payments_party_idx', columns: {#partyId})
class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get partyId => integer().references(Parties, #id)();
  IntColumn get saleId => integer().nullable().references(Sales, #id)();
  IntColumn get purchaseId => integer().nullable().references(Purchases, #id)();
  IntColumn get accountId => integer().nullable().references(Accounts, #id)();
  IntColumn get direction => intEnum<PaymentDirection>()();
  IntColumn get amount => integer()();
  TextColumn get method => text().withDefault(const Constant('cash'))();
  DateTimeColumn get paidAt => dateTime()();
  TextColumn get note => text().nullable()();
}

class AppStrings {
  AppStrings._();

  static const String appName = 'Amar Pharmacy';

  static const String appSubtitle = 'Pharmacy Management Software';
  static const String signIn = 'Sign in';
  static const String signUp = 'Sign up';
  static const String createAccount = 'Create account';
  static const String noAccount = "Don't have an account?";
  static const String haveAccount = 'Already have an account?';
  static const String email = 'Email';
  static const String password = 'Password';
  static const String showPassword = 'Show password';
  static const String hidePassword = 'Hide password';
  static const String emailRequired = 'Enter your email address';
  static const String emailInvalid = 'Enter a valid email address';
  static const String passwordRequired = 'Enter your password';
  static const String passwordTooShort = 'Use at least 6 characters';
  static const String invalidCredentials = 'Incorrect email or password';
  static const String signInFailed =
      'Unable to continue. Check your connection and try again.';
  static const String signUpSuccess =
      'Account created. Check your email to confirm, then sign in.';
  static const String signOut = 'Sign out';
  static const String deleteAccount = 'Delete account';
  static const String deleteAccountMessage =
      'This permanently deletes your account, your cloud backup, and all data on this device. This cannot be undone.';
  static const String deleteAccountFailed =
      'Could not delete the account. Check your connection and try again.';
  static const String deleteAccountSetupMissing =
      'Account deletion is not set up yet. Run supabase/delete_account.sql in Supabase.';

  static const String sales = 'Sales';
  static const String purchases = 'Purchases';
  static const String expired = 'Expired';
  static const String daysLeft = '%s days';
  static const String unitsLeft = '%s left';
  static const String batchLabel = 'Batch %s';
  static const String receivable = 'Owed by customers';
  static const String noRecentSales = 'No sales yet';
  static const String today = 'Today';
  static const String last7Days = 'Last 7 days';
  static const String thisMonth = 'This month';
  static const String profit = 'Profit';
  static const String invoices = 'Invoices';
  static const String stockValue = 'Stock value';
  static const String type = 'Type';
  static const String expiry = 'Expiry';
  static const String dues = 'Dues';
  static const String youReceive = 'To receive';
  static const String youPay = 'To pay';
  static const String stockAlerts = 'Stock alerts';
  static const String lowStockLevel = 'Low stock level (units)';
  static const String expiryWarningDays = 'Expiry warning (days)';
  static const String account = 'Account';
  static const String signedInAs = 'Signed in as';
  static const String signOutMessage = 'Sign out of this device?';
  static const String saved = 'Saved';
  static const String language = 'Language';
  static const String general = 'General';
  static const String currencySymbol = 'Currency symbol';
  static const String defaultTabletsPerStrip = 'Default tablets per strip';
  static const String cloudSync = 'Cloud sync';
  static const String syncHint =
      'Back up your pharmacy data to your account and restore it on another device.';
  static const String syncNow = 'Sync now';
  static const String syncComplete = 'Synced successfully';
  static const String syncFailed =
      'Sync failed. Check your connection and try again.';
  static const String lastSynced = 'Last synced';
  static const String neverSynced = 'Never';
  static const String restoreCloud = 'Restore from cloud';
  static const String restoreMessage =
      'This replaces all data on this device with your cloud backup. Continue?';
  static const String restoreDone = 'Restored from cloud backup';
  static const String noBackup = 'No cloud backup found';
  static const String backupVersionMismatch =
      'The backup was made with a different app version';
  static const String syncSetupMissing =
      'Cloud backup is not set up yet. Run supabase/backups.sql in Supabase.';
  static const String clearAll = 'Clear all';
  static const String saleComplete = 'Sale completed';
  static const String medicineInventory = 'Medicine inventory';
  static const String currentInvoice = 'Current invoice';
  static const String filterAll = 'All medicines';
  static const String colItem = 'Item';
  static const String colQty = 'Qty';
  static const String colPrice = 'Price';
  static const String showingCount = 'Showing %s medicines';
  static const String cartSummary = '%s items · %s units';
  static const String notifications = 'Notifications';
  static const String about = 'About';
  static const String billing = 'Billing';
  static const String cart = 'Cart';
  static const String cartEmpty = 'Tap a medicine on the left to add it';
  static const String noStockResults = 'No medicines in stock';
  static const String pieces = 'Pieces';
  static const String subtotal = 'Subtotal';
  static const String discount = 'Discount';
  static const String grandTotal = 'Grand total';
  static const String completeSale = 'Complete sale';
  static const String addCustomer = 'Add customer';
  static const String walkInFull = 'Walk-in sales must be paid in full';
  static const String discountTooHigh = 'Discount is more than the subtotal';
  static const String maxStock = 'Max %s';
  static const String notEnoughStock = 'Not enough stock for %s';
  static const String newPurchase = 'New Purchase';
  static const String noPurchases = 'No purchases yet';
  static const String supplier = 'Supplier';
  static const String walkIn = 'Walk-in';
  static const String addSupplier = 'Add supplier';
  static const String nameExists = 'Name already exists';
  static const String add = 'Add';
  static const String phone = 'Phone';
  static const String date = 'Date';
  static const String items = 'Items';
  static const String addItem = 'Add item';
  static const String newMedicine = 'New medicine';
  static const String medicine = 'Medicine';
  static const String markPaid = 'Mark as paid';
  static const String markPaidMessage =
      'Mark this purchase as fully paid? Due amount: %s';
  static const String paidAmount = 'Paid amount';
  static const String dueAmount = 'Due amount';
  static const String selectMedicine = 'Select a medicine';
  static const String itemRequired = 'Add at least one item';
  static const String paidTooHigh = 'Paid is more than the total';
  static const String reports = 'Reports';
  static const String settings = 'Settings';

  static const String customers = 'Customers';
  static const String suppliers = 'Suppliers';
  static const String totalPurchases = 'Total purchases';
  static const String totalPaid = 'Total paid';
  static const String outstandingDue = 'Amount to receive';
  static const String outstandingPayable = 'Amount to pay';
  static const String noDue = 'No due';
  static const String searchParties = 'Search by name or phone...';
  static const String allCustomers = 'All customers';
  static const String allSuppliers = 'All suppliers';
  static const String withDues = 'With dues';
  static const String editCustomer = 'Edit customer';
  static const String editSupplier = 'Edit supplier';
  static const String deleteCustomer = 'Delete customer';
  static const String deleteSupplier = 'Delete supplier';
  static const String deleteCustomerMessage =
      'This permanently deletes this customer. Customers with transactions cannot be deleted.';
  static const String deleteSupplierMessage =
      'This permanently deletes this supplier. Suppliers with transactions cannot be deleted.';
  static const String customerInUse =
      'This customer has transactions and cannot be deleted.';
  static const String supplierInUse =
      'This supplier has transactions and cannot be deleted.';
  static const String deleteFailed = 'Could not delete. Please try again.';
  static const String noCustomers = 'No customers yet';
  static const String noSuppliers = 'No suppliers yet';
  static const String address = 'Address';
  static const String addressOptional = 'Address (optional)';
  static const String phoneOptional = 'Phone (optional)';
  static const String representativeName = 'Representative name';
  static const String representativePhone = 'Representative phone';
  static const String representativeNameOptional =
      'Representative name (optional)';
  static const String representativePhoneOptional =
      'Representative phone (optional)';
  static const String openingDue = 'Opening due';
  static const String addOpeningDue = 'Add opening due';
  static const String correctOpeningDue = 'Correct opening due';
  static const String openingDueHint =
      'Add dues from before you started using the app. This is not a sale or purchase.';
  static const String correctOpeningDueHint =
      'Set the correct current opening due. Sales and purchases are not changed.';
  static const String openingDueAmount = 'Opening due amount';
  static const String openingDueSaved = 'Opening due added';
  static const String openingDueUpdated = 'Opening due updated';
  static const String collectPayment = 'Collect due';
  static const String recordPayment = 'Pay supplier';
  static const String paymentAmount = 'Amount';
  static const String paymentDate = 'Payment date';
  static const String note = 'Note';
  static const String noteOptional = 'Note (optional)';
  static const String useFullDue = 'Use full due';
  static const String collect = 'Collect';
  static const String pay = 'Pay';
  static const String paymentSaved = 'Payment recorded';
  static const String paymentFailed = 'Could not record the payment';
  static const String amountTooHigh = 'Amount is more than the due';
  static const String salesHistory = 'Sales history';
  static const String purchaseHistory = 'Purchase history';
  static const String paymentHistory = 'Payment history';
  static const String noPayments = 'No payments yet';
  static const String upcomingPayments = 'Upcoming payments';
  static const String overdue = 'Overdue';
  static const String upcoming = 'Upcoming';
  static const String paymentDueDate = 'Payment due date';
  static const String dueDateOptional = 'Payment due date (optional)';
  static const String supplierInvoiceOptional =
      'Supplier invoice no. (optional)';
  static const String noDueInvoices = 'No unpaid invoices with a due date';
  static const String allTime = 'All time';
  static const String appliedTo = 'Applied to';
  static const String clear = 'Clear';

  static const String accounts = 'Accounts';
  static const String overview = 'Overview';
  static const String transactions = 'Transactions';
  static const String expenses = 'Expenses';
  static const String totalBalance = 'Total available balance';
  static const String allAccounts = 'All accounts';
  static const String allTypes = 'All types';
  static const String allCategories = 'All categories';
  static const String todayReceived = "Today's money received";
  static const String todayPaid = "Today's money paid";
  static const String todayExpenses = "Today's expenses";
  static const String addMoney = 'Add money';
  static const String withdrawMoney = 'Withdraw money';
  static const String addExpense = 'Add expense';
  static const String transferMoney = 'Transfer money';
  static const String openingBalances = 'Opening balances';
  static const String setOpeningBalances = 'Set opening balances';
  static const String openingBalance = 'Opening balance';
  static const String accountsStartedOn = 'Accounts started on';
  static const String paymentAccount = 'Payment account';
  static const String fromAccount = 'From account';
  static const String toAccount = 'To account';
  static const String expenseCategory = 'Expense category';
  static const String newCategory = 'New category';
  static const String categoryName = 'Category name';
  static const String searchTransactions = 'Search description or reference...';
  static const String description = 'Description';
  static const String received = 'Received';
  static const String reference = 'Reference';
  static const String salePayment = 'Sale payment';
  static const String purchasePayment = 'Purchase payment';
  static const String customerPayment = 'Customer payment';
  static const String supplierPayment = 'Supplier payment';
  static const String expense = 'Expense';
  static const String ownerDeposit = 'Owner deposit';
  static const String ownerWithdrawal = 'Owner withdrawal';
  static const String transfer = 'Transfer';
  static const String insufficientBalance =
      'Not enough balance in %s. Add money in Accounts or choose another account.';
  static const String invalidAccount = 'Select a valid account';
  static const String sameAccount = 'Choose two different accounts';
  static const String openingBalanceTooLow =
      'Opening balance is too low for the recorded transactions in %s.';
  static const String active = 'Active';
  static const String cancelled = 'Cancelled';
  static const String noTransactions = 'No transactions yet';
  static const String noExpenses = 'No expenses yet';
  static const String expenseSaved = 'Expense saved';
  static const String expenseUpdated = 'Expense updated';
  static const String expenseCancelled = 'Expense cancelled';
  static const String expenseFailed = 'Could not save the expense';
  static const String cancelExpense = 'Cancel expense';
  static const String cancelExpenseMessage =
      'Cancel this expense? The amount will be returned to the account.';
  static const String editExpense = 'Edit expense';
  static const String notRecorded = 'Not recorded';
  static const String availableBalance = 'Available balance';
  static const String accountingStartHint =
      'Transactions cannot be dated before the accounts start date.';
  static const String transactionBeforeStart =
      'Transactions cannot be dated before the accounting start date.';
  static const String cancelTransaction = 'Cancel transaction';
  static const String cancelTransactionMessage =
      'Cancel this transaction? A reversal will be recorded and the original history will be kept.';
  static const String transactionCancelled = 'Transaction cancelled';
  static const String alreadyCancelled =
      'This transaction is already cancelled';
  static const String depositCancelled = 'Deposit cancelled';
  static const String withdrawalCancelled = 'Withdrawal cancelled';
  static const String transferCancelled = 'Transfer cancelled';

  static const String save = 'Save';
  static const String cancel = 'Cancel';
  static const String delete = 'Delete';
  static const String edit = 'Edit';
  static const String loading = 'Loading...';
  static const String preparingWorkspace = 'Preparing your workspace...';
  static const String noData = 'No data found';
  static const String somethingWentWrong = 'Something went wrong';
  static const String retry = 'Retry';

  static const String minimize = 'Minimize';
  static const String maximize = 'Maximize';
  static const String restore = 'Restore';
  static const String close = 'Close';
  static const String home = 'Home';
  static const String medicines = 'Medicines';
  static const String searchMedicine =
      'Search medicine by name, generic or batch...';
  static const String newSale = 'New Sale';
  static const String alerts = 'Alerts';
  static const String todaysSales = "Today's Sales";
  static const String todaysProfit = "Today's Profit";
  static const String totalDue = 'Total Due';
  static const String sinceYesterday = 'Since yesterday';
  static const String salesOverview = 'Sales Overview';
  static const String thisYear = 'This year';
  static const String expiringSoon = 'Expiring Soon';
  static const String lowStock = 'Low Stock';
  static const String recentSales = 'Recent Sales';
  static const String viewAll = 'View all';
  static const String invoice = 'Invoice';
  static const String customer = 'Customer';
  static const String total = 'Total';
  static const String paid = 'Paid';
  static const String due = 'Due';
  static const String partial = 'Partial';
  static const String view = 'View';
  static const String nothingToShow = 'Nothing to show';
  static const String addMedicine = 'Add Medicine';
  static const String editMedicine = 'Edit Medicine';
  static const String deleteMedicine = 'Delete medicine';
  static const String deleteMedicineMessage =
      'This permanently deletes the medicine and all of its batches. Medicines used in sales or purchases cannot be deleted.';
  static const String medicineInUse =
      'This medicine has sales or purchase records and cannot be deleted.';
  static const String name = 'Name';
  static const String genericName = 'Generic name';
  static const String company = 'Company';
  static const String category = 'Category';
  static const String soldAs = 'Sold as';
  static const String tabletsPerStrip = 'Tablets per strip';
  static const String piecesPerBox = 'Pieces per box (optional)';
  static const String tablets = 'tablets';
  static const String batches = 'Batches';
  static const String addBatch = 'Add batch';
  static const String removeBatch = 'Remove batch';
  static const String batchNumber = 'Batch no.';
  static const String expiryDate = 'Expiry date';
  static const String purchasePrice = 'Purchase price';
  static const String salePrice = 'Sale price';
  static const String quantity = 'Quantity';
  static const String stock = 'Stock';
  static const String nearestExpiry = 'Nearest expiry';
  static const String inStock = 'In stock';
  static const String outOfStock = 'Out of stock';
  static const String fieldRequired = 'This field is required';
  static const String invalidNumber = 'Enter a valid number';
  static const String duplicateBatch = 'Batch numbers must be unique';
  static const String saveFailed = 'Could not save. Please try again.';
  static const String noMedicines =
      'No medicines found. Add your first medicine.';
  static const String back = 'Back';
  static const String mergeBatchTitle = 'Batch already exists';
  static const String mergeBatchMessage =
      'Batch %s already exists for this medicine. Add the quantity (%s) to the existing batch?';
  static const String addQuantity = 'Add quantity';
}

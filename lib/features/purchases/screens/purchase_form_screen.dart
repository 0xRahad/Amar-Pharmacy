import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/app_database.dart';
import '../../../data/models/account_models.dart';
import '../../../data/models/purchase_models.dart';
import '../../../data/providers.dart';
import '../../home/providers/dashboard_provider.dart';
import '../../../shared/widgets/account_dropdown.dart';
import '../../../shared/widgets/add_party_dialog.dart';
import '../../../shared/widgets/app_autocomplete_field.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_date_picker.dart';
import '../../../shared/widgets/app_dropdown_field.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/icon_action_button.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../medicines/screens/medicine_form_screen.dart';
import '../providers/purchase_provider.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../core/localization/translator.dart';

class _ItemFields {
  _ItemFields(VoidCallback onChanged)
    : search = TextEditingController(),
      number = TextEditingController(),
      expiryText = TextEditingController(),
      purchase = TextEditingController(),
      sale = TextEditingController(),
      quantity = TextEditingController() {
    purchase.addListener(onChanged);
    quantity.addListener(onChanged);
  }

  final Key key = UniqueKey();
  final FocusNode focus = FocusNode();
  final TextEditingController search;
  final TextEditingController number;
  final TextEditingController expiryText;
  final TextEditingController purchase;
  final TextEditingController sale;
  final TextEditingController quantity;
  Medicine? medicine;
  DateTime? expiry;

  int get lineTotal =>
      (Money.parse(purchase.text) ?? 0) *
      (int.tryParse(quantity.text.trim()) ?? 0);

  void dispose() {
    focus.dispose();
    search.dispose();
    number.dispose();
    expiryText.dispose();
    purchase.dispose();
    sale.dispose();
    quantity.dispose();
  }
}

class PurchaseFormScreen extends ConsumerStatefulWidget {
  const PurchaseFormScreen({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  ConsumerState<PurchaseFormScreen> createState() => _PurchaseFormScreenState();
}

class _PurchaseFormScreenState extends ConsumerState<PurchaseFormScreen> {
  static const double _fieldHeight = 48;

  final ScrollController _scroll = ScrollController();
  final _formKey = GlobalKey<FormState>();
  final _paid = TextEditingController();
  final _dateText = TextEditingController();
  final _dueDateText = TextEditingController();
  final _invoiceNumber = TextEditingController();
  final List<_ItemFields> _items = [];

  Party? _supplier;
  DateTime _date = DateTime.now();
  DateTime? _dueDate;
  int? _accountId;
  _ItemFields? _newMedicineTarget;
  bool _addingMedicine = false;
  bool _saving = false;
  String? _error;
  Future<void> _numberQueue = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _dateText.text = AppFormat.date.format(_date);
    _paid.addListener(_refresh);
    _addItem();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _paid.dispose();
    _dateText.dispose();
    _dueDateText.dispose();
    _invoiceNumber.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  _ItemFields _addItem() {
    final item = _ItemFields(_refresh);
    setState(() => _items.add(item));
    _autoNumber(item);
    return item;
  }

  void _removeItem(_ItemFields item) {
    setState(() => _items.remove(item));
    WidgetsBinding.instance.addPostFrameCallback((_) => item.dispose());
  }

  Future<String> _nextNumber() {
    return ref
        .read(medicineRepositoryProvider)
        .nextBatchNumber(
          reserved: _items
              .map((i) => i.number.text.trim())
              .where((n) => n.isNotEmpty),
        );
  }

  void _autoNumber(_ItemFields item) {
    _numberQueue = _numberQueue.then((_) async {
      final number = await _nextNumber();
      if (!mounted ||
          !_items.contains(item) ||
          item.number.text.trim().isNotEmpty) {
        return;
      }
      item.number.text = number;
    });
  }

  int get _total => _items.fold(0, (sum, item) => sum + item.lineTotal);

  int get _paidValue => Money.parse(_paid.text) ?? _total;

  int get _due => (_total - _paidValue).clamp(0, _total);

  Future<void> _pickDate() async {
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    DateTime? startDate;
    if (accounts.isNotEmpty) {
      final earliest = accounts
          .map((account) => account.createdAt)
          .reduce((left, right) => left.isBefore(right) ? left : right);
      startDate = DateTime(earliest.year, earliest.month, earliest.day);
    }
    final picked = await showAppDatePicker(
      context,
      initialDate: _date,
      firstDate: startDate,
    );
    if (picked == null) return;
    setState(() {
      _date = picked;
      _dateText.text = AppFormat.date.format(picked);
    });
  }

  Future<void> _pickDueDate() async {
    final picked = await showAppDatePicker(context, initialDate: _dueDate);
    if (picked == null) return;
    setState(() {
      _dueDate = picked;
      _dueDateText.text = AppFormat.date.format(picked);
    });
  }

  Future<void> _pickExpiry(_ItemFields item) async {
    final picked = await showAppDatePicker(context, initialDate: item.expiry);
    if (picked == null) return;
    setState(() {
      item.expiry = picked;
      item.expiryText.text = AppFormat.date.format(picked);
    });
  }

  Future<void> _selectMedicine(_ItemFields item, Medicine medicine) async {
    item.medicine = medicine;
    final prices = await ref
        .read(purchaseRepositoryProvider)
        .lastPrices(medicine.id);
    if (!mounted || item.medicine?.id != medicine.id) return;
    final purchase = prices.purchasePrice;
    final sale = prices.salePrice;
    if (purchase != null && item.purchase.text.trim().isEmpty) {
      item.purchase.text = Money.edit(purchase);
    }
    if (sale != null && item.sale.text.trim().isEmpty) {
      item.sale.text = Money.edit(sale);
    }
  }

  Future<void> _addSupplier(List<Party> suppliers) async {
    final result = await showAddPartyDialog(
      context,
      title: AppStrings.addSupplier,
      existingNames: suppliers.map((s) => s.name.toLowerCase()).toSet(),
    );
    if (result == null) return;
    final party = await ref
        .read(partyRepositoryProvider)
        .add(PartyType.supplier, result.name, result.phone);
    if (mounted) setState(() => _supplier = party);
  }

  void _openNewMedicine() {
    final target = _items.where((i) => i.medicine == null).firstOrNull;
    setState(() {
      _newMedicineTarget = target ?? _addItem();
      _addingMedicine = true;
    });
  }

  Future<void> _medicineCreated(int id) async {
    final detail = await ref.read(medicineRepositoryProvider).getDetail(id);
    final target = _newMedicineTarget;
    if (detail == null || target == null || !_items.contains(target)) return;
    target.search.text = detail.medicine.name;
    await _selectMedicine(target, detail.medicine);
  }

  String? _quantity(String? value) {
    final number = int.tryParse(value?.trim() ?? '');
    return number == null || number <= 0 ? AppStrings.invalidNumber : null;
  }

  String? _price(String? value) =>
      Money.parse(value ?? '') == null ? AppStrings.invalidNumber : null;

  String? _optionalPrice(String? value) =>
      (value == null || value.trim().isEmpty) ? null : _price(value);

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    if (_items.isEmpty) {
      setState(() => _error = AppStrings.itemRequired);
      return;
    }
    if (_paidValue > _total) {
      setState(() => _error = AppStrings.paidTooHigh);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final invoiceNumber = _invoiceNumber.text.trim();
      final input = PurchaseInput(
        partyId: _supplier?.id,
        purchasedAt: _date,
        paid: Money.parse(_paid.text),
        dueDate: _dueDate,
        invoiceNumber: invoiceNumber.isEmpty ? null : invoiceNumber,
        accountId: _accountId,
        items: [
          for (final item in _items)
            PurchaseItemInput(
              medicineId: item.medicine!.id,
              batchNumber: item.number.text.trim(),
              expiryDate: item.expiry,
              purchasePrice: Money.parse(item.purchase.text)!,
              salePrice:
                  Money.parse(item.sale.text) ??
                  Money.parse(item.purchase.text)!,
              quantity: int.parse(item.quantity.text.trim()),
            ),
        ],
      );
      await ref.read(purchaseRepositoryProvider).save(input);
      ref.invalidate(dashboardProvider);
      if (mounted) widget.onClose();
    } on TransactionBeforeStartException {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = AppStrings.transactionBeforeStart;
        });
      }
    } on InsufficientBalanceException catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = tr(AppStrings.insufficientBalance)
              .replaceFirst('%s', tr(error.accountName));
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = AppStrings.saveFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: _addingMedicine, child: _page(context)),
        if (_addingMedicine)
          MedicineFormScreen(
            onSaved: _medicineCreated,
            onClose: () => setState(() => _addingMedicine = false),
          ),
      ],
    );
  }

  Widget _page(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final suppliers = ref.watch(suppliersProvider).value ?? const <Party>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconActionButton(
              icon: Icons.arrow_back_rounded,
              tooltip: AppStrings.back,
              onPressed: _saving ? () {} : widget.onClose,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                AppStrings.newPurchase,
                style: textTheme.headlineSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Scrollbar(
                      controller: _scroll,
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        controller: _scroll,
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _header(suppliers),
                              const SizedBox(height: AppSpacing.xl),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      AppStrings.items,
                                      style: textTheme.titleMedium,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: _saving
                                        ? null
                                        : _openNewMedicine,
                                    icon: const Icon(
                                      Icons.medication_outlined,
                                      size: 18,
                                    ),
                                    label: const Text(AppStrings.newMedicine),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  TextButton.icon(
                                    onPressed: _saving ? null : _addItem,
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 18,
                                    ),
                                    label: const Text(AppStrings.addItem),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              for (final item in _items)
                                Padding(
                                  key: item.key,
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.md,
                                  ),
                                  child: _itemCard(item),
                                ),
                              const SizedBox(height: AppSpacing.lg),
                              _summary(textTheme),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _error ?? '',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _saving ? null : () => widget.onClose(),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            minimumSize: const Size(0, AppSpacing.buttonHeight),
                          ),
                          child: const Text(AppStrings.cancel),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        SizedBox(
                          width: 160,
                          child: PrimaryButton(
                            label: AppStrings.save,
                            isLoading: _saving,
                            onPressed: _save,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _header(List<Party> suppliers) {
    final names = [AppStrings.walkIn, ...suppliers.map((s) => s.name)];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Row(
            children: [
              Expanded(
                child: AppDropdownField(
                  key: ValueKey(_supplier?.id),
                  label: AppStrings.supplier,
                  items: names,
                  value: _supplier?.name ?? AppStrings.walkIn,
                  onChanged: (name) => setState(
                    () => _supplier = suppliers
                        .where((s) => s.name == name)
                        .firstOrNull,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconActionButton(
                icon: Icons.person_add_alt_1_outlined,
                tooltip: AppStrings.addSupplier,
                size: _fieldHeight,
                onPressed: () => _addSupplier(suppliers),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          flex: 2,
          child: AppTextField(
            controller: _invoiceNumber,
            label: AppStrings.supplierInvoiceOptional,
            enabled: !_saving,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          flex: 2,
          child: AppTextField(
            controller: _dateText,
            label: AppStrings.date,
            icon: Icons.calendar_today_outlined,
            readOnly: true,
            onTap: _saving ? null : _pickDate,
          ),
        ),
      ],
    );
  }

  Widget _itemCard(_ItemFields item) {
    const gap = SizedBox(width: AppSpacing.lg);
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    const money = TextInputType.numberWithOptions(decimal: true);

    return AppCard(
      color: AppColors.canvas,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: AppAutocompleteField<Medicine>(
                  controller: item.search,
                  focusNode: item.focus,
                  label: AppStrings.medicine,
                  enabled: !_saving,
                  optionsBuilder: (query) =>
                      ref.read(medicineRepositoryProvider).search(query),
                  labelOf: (medicine) => medicine.name,
                  onSelected: (medicine) => _selectMedicine(item, medicine),
                  onChanged: (text) {
                    if (item.medicine != null && item.medicine!.name != text) {
                      item.medicine = null;
                    }
                  },
                  validator: (_) =>
                      item.medicine == null ? AppStrings.selectMedicine : null,
                ),
              ),
              gap,
              Expanded(
                flex: 2,
                child: AppTextField(
                  controller: item.quantity,
                  label: AppStrings.quantity,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: _quantity,
                  enabled: !_saving,
                ),
              ),
              gap,
              Expanded(
                flex: 3,
                child: AppTextField(
                  controller: item.purchase,
                  label: AppStrings.purchasePrice,
                  keyboardType: money,
                  inputFormatters: decimal,
                  validator: _price,
                  enabled: !_saving,
                ),
              ),
              gap,
              Expanded(
                flex: 3,
                child: AppTextField(
                  controller: item.sale,
                  label: AppStrings.salePrice,
                  keyboardType: money,
                  inputFormatters: decimal,
                  validator: _optionalPrice,
                  enabled: !_saving,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconActionButton(
                icon: Icons.delete_outline_rounded,
                tooltip: AppStrings.removeBatch,
                color: AppColors.error,
                size: _fieldHeight,
                onPressed: () => _removeItem(item),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                flex: 4,
                child: AppTextField(
                  controller: item.number,
                  label: AppStrings.batchNumber,
                  enabled: !_saving,
                ),
              ),
              gap,
              Expanded(
                flex: 4,
                child: AppTextField(
                  controller: item.expiryText,
                  label: AppStrings.expiryDate,
                  icon: Icons.calendar_today_outlined,
                  readOnly: true,
                  onTap: _saving ? null : () => _pickExpiry(item),
                ),
              ),
              gap,
              Expanded(
                flex: 4,
                child: Text(
                  '${tr(AppStrings.total)}: ${Money.edit(item.lineTotal)}',
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + _fieldHeight),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summary(TextTheme textTheme) {
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    const money = TextInputType.numberWithOptions(decimal: true);
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final accountId = _accountId ?? defaultAccountId(accounts);
    final balance = accountId == null
        ? null
        : ref.watch(accountBalanceProvider(accountId)).value;

    Widget line(String label, String value, {bool strong = false}) => Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: strong ? textTheme.titleSmall : textTheme.bodyMedium,
          ),
        ),
        Text(
          value,
          style: strong ? textTheme.titleMedium : textTheme.bodyMedium,
        ),
      ],
    );

    return Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        width: 360,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            line(AppStrings.total, Money.edit(_total), strong: true),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _paid,
              label: AppStrings.paidAmount,
              keyboardType: money,
              inputFormatters: decimal,
              validator: _optionalPrice,
              enabled: !_saving,
            ),
            if (_paidValue > 0) ...[
              const SizedBox(height: AppSpacing.md),
              AccountDropdown(
                accounts: accounts,
                value: accountId,
                onChanged: (id) => setState(() => _accountId = id),
              ),
              if (balance != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${tr(AppStrings.availableBalance)}: ${Money.format(balance)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _dueDateText,
                    label: AppStrings.dueDateOptional,
                    icon: Icons.calendar_today_outlined,
                    readOnly: true,
                    onTap: _saving ? null : _pickDueDate,
                  ),
                ),
                if (_dueDate != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  IconActionButton(
                    icon: Icons.close_rounded,
                    tooltip: AppStrings.clear,
                    size: _fieldHeight,
                    onPressed: _saving
                        ? () {}
                        : () => setState(() {
                            _dueDate = null;
                            _dueDateText.clear();
                          }),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            line(AppStrings.dueAmount, Money.edit(_due), strong: true),
          ],
        ),
      ),
    );
  }
}

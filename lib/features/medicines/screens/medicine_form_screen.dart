import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/constants/medicine_options.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/money.dart';
import '../../../data/models/medicine_models.dart';
import '../../../data/providers.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_dropdown_field.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/app_date_picker.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/icon_action_button.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../core/localization/translator.dart';

class _BatchFields {
  _BatchFields({
    this.id,
    this.expiry,
    this.loose = 0,
    String number = '',
    String purchase = '',
    String sale = '',
    String quantity = '',
  }) : number = TextEditingController(text: number),
       purchase = TextEditingController(text: purchase),
       sale = TextEditingController(text: sale),
       quantity = TextEditingController(text: quantity),
       expiryText = TextEditingController(
         text: expiry == null ? '' : AppFormat.date.format(expiry),
       );

  final Key key = UniqueKey();
  final int? id;
  final int loose;
  DateTime? expiry;
  final TextEditingController number;
  final TextEditingController expiryText;
  final TextEditingController purchase;
  final TextEditingController sale;
  final TextEditingController quantity;

  void dispose() {
    number.dispose();
    expiryText.dispose();
    purchase.dispose();
    sale.dispose();
    quantity.dispose();
  }
}

class MedicineFormScreen extends ConsumerStatefulWidget {
  const MedicineFormScreen({
    super.key,
    required this.onClose,
    this.onSaved,
    this.existing,
  });

  final VoidCallback onClose;
  final ValueChanged<int>? onSaved;
  final MedicineDetail? existing;

  @override
  ConsumerState<MedicineFormScreen> createState() => _MedicineFormScreenState();
}

class _MedicineFormScreenState extends ConsumerState<MedicineFormScreen> {
  final ScrollController _scroll = ScrollController();

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _generic;
  late final TextEditingController _company;
  late final TextEditingController _tabletsPerStrip;
  late final TextEditingController _piecesPerBox;
  String? _category;
  String? _unit;
  final List<_BatchFields> _batches = [];

  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final detail = widget.existing;
    final medicine = detail?.medicine;
    _name = TextEditingController(text: medicine?.name ?? '');
    _generic = TextEditingController(text: medicine?.genericName ?? '');
    _company = TextEditingController(text: medicine?.company ?? '');
    final perUnit = medicine?.piecesPerUnit;
    _tabletsPerStrip = TextEditingController(
      text: medicine?.unit == MedicineOptions.strip && perUnit != null
          ? '$perUnit'
          : '${ref.read(settingsProvider).value?.defaultTabletsPerStrip ?? MedicineOptions.defaultTabletsPerStrip}',
    );
    _piecesPerBox = TextEditingController(
      text: medicine?.unit == MedicineOptions.box && perUnit != null
          ? '$perUnit'
          : '',
    );
    _category = medicine?.category;
    _unit = medicine?.unit ?? MedicineOptions.strip;

    if (detail == null) {
      final first = _BatchFields();
      _batches.add(first);
      _autoNumber(first);
    } else {
      for (final batch in detail.batches) {
        _batches.add(
          _BatchFields(
            id: batch.id,
            expiry: batch.expiryDate,
            loose: batch.looseQuantity,
            number: batch.batchNumber,
            purchase: Money.edit(batch.purchasePrice),
            sale: Money.edit(batch.salePrice),
            quantity: '${batch.quantity}',
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _name.dispose();
    _generic.dispose();
    _company.dispose();
    _tabletsPerStrip.dispose();
    _piecesPerBox.dispose();
    for (final batch in _batches) {
      batch.dispose();
    }
    super.dispose();
  }

  String? _required(String? value) {
    return (value == null || value.trim().isEmpty)
        ? AppStrings.fieldRequired
        : null;
  }

  String? _positiveInt(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    return (parsed == null || parsed < 1) ? AppStrings.invalidNumber : null;
  }

  String? _optionalPositiveInt(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return _positiveInt(value);
  }

  int? get _piecesPerUnit {
    return switch (_unit) {
      MedicineOptions.strip => int.parse(_tabletsPerStrip.text.trim()),
      MedicineOptions.box => int.tryParse(_piecesPerBox.text.trim()),
      _ => null,
    };
  }

  String? _nonNegativeInt(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    return (parsed == null || parsed < 0) ? AppStrings.invalidNumber : null;
  }

  String? _price(String? value) {
    return Money.parse(value ?? '') == null ? AppStrings.invalidNumber : null;
  }

  String? _optional(String text) {
    final value = text.trim();
    return value.isEmpty ? null : value;
  }

  Future<void> _pickDate(_BatchFields batch) async {
    final picked = await showAppDatePicker(context, initialDate: batch.expiry);
    if (picked == null) return;
    setState(() {
      batch.expiry = picked;
      batch.expiryText.text = AppFormat.date.format(picked);
    });
  }

  Future<void> _numberQueue = Future<void>.value();

  Future<String> _nextNumber() {
    return ref
        .read(medicineRepositoryProvider)
        .nextBatchNumber(
          reserved: _batches
              .map((b) => b.number.text.trim())
              .where((number) => number.isNotEmpty),
        );
  }

  void _autoNumber(_BatchFields batch) {
    _numberQueue = _numberQueue.then((_) async {
      final number = await _nextNumber();
      if (!mounted ||
          !_batches.contains(batch) ||
          batch.number.text.trim().isNotEmpty) {
        return;
      }
      batch.number.text = number;
    });
  }

  void _addBatch() {
    final batch = _BatchFields();
    setState(() => _batches.add(batch));
    _autoNumber(batch);
  }

  String _key(_BatchFields batch) => batch.number.text.trim().toLowerCase();

  Future<bool> _mergeExistingBatches() async {
    for (final row in List.of(_batches)) {
      if (row.id != null) continue;
      final existing = _batches
          .where((b) => b.id != null && _key(b) == _key(row))
          .firstOrNull;
      if (existing == null) continue;

      final added = int.parse(row.quantity.text.trim());
      final merge = await showConfirmDialog(
        context,
        title: AppStrings.mergeBatchTitle,
        message: tr(AppStrings.mergeBatchMessage)
            .replaceFirst('%s', existing.number.text.trim())
            .replaceFirst('%s', '$added'),
        confirmLabel: AppStrings.addQuantity,
        danger: false,
      );
      if (!merge || !mounted) return false;

      final current = int.parse(existing.quantity.text.trim());
      existing.quantity.text = '${current + added}';
      setState(() => _batches.remove(row));
      row.dispose();
    }
    return true;
  }

  void _removeBatch(_BatchFields batch) {
    setState(() => _batches.remove(batch));
    batch.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      for (final batch in _batches) {
        if (batch.number.text.trim().isEmpty) {
          batch.number.text = await _nextNumber();
        }
      }

      if (!await _mergeExistingBatches()) {
        if (mounted) setState(() => _saving = false);
        return;
      }

      if (_batches.map(_key).toSet().length != _batches.length) {
        if (mounted) {
          setState(() {
            _saving = false;
            _error = AppStrings.duplicateBatch;
          });
        }
        return;
      }

      await _persist();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = AppStrings.saveFailed;
        });
      }
    }
  }

  Future<void> _persist() async {
    final input = MedicineInput(
      id: widget.existing?.medicine.id,
      name: _name.text.trim(),
      genericName: _optional(_generic.text),
      company: _optional(_company.text),
      category: _category,
      unit: _unit!,
      piecesPerUnit: _piecesPerUnit,
      batches: [
        for (final batch in _batches)
          BatchInput(
            id: batch.id,
            batchNumber: batch.number.text.trim(),
            expiryDate: batch.expiry!,
            purchasePrice: Money.parse(batch.purchase.text)!,
            salePrice: Money.parse(batch.sale.text)!,
            quantity: int.parse(batch.quantity.text.trim()),
            looseQuantity: batch.loose,
          ),
      ],
    );

    final id = await ref.read(medicineRepositoryProvider).save(input);
    if (!mounted) return;
    widget.onSaved?.call(id);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
                _isEdit ? AppStrings.editMedicine : AppStrings.addMedicine,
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
                              _pair(
                                AppTextField(
                                  controller: _name,
                                  label: AppStrings.name,
                                  validator: _required,
                                  textInputAction: TextInputAction.next,
                                  enabled: !_saving,
                                ),
                                AppTextField(
                                  controller: _generic,
                                  label: AppStrings.genericName,
                                  textInputAction: TextInputAction.next,
                                  enabled: !_saving,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              _pair(
                                AppTextField(
                                  controller: _company,
                                  label: AppStrings.company,
                                  textInputAction: TextInputAction.next,
                                  enabled: !_saving,
                                ),
                                AppDropdownField(
                                  label: AppStrings.category,
                                  items: MedicineOptions.categories,
                                  value: _category,
                                  onChanged: (value) =>
                                      setState(() => _category = value),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              _pair(
                                AppDropdownField(
                                  label: AppStrings.soldAs,
                                  items: MedicineOptions.soldAs,
                                  value: _unit,
                                  onChanged: (value) =>
                                      setState(() => _unit = value),
                                ),
                                _extraField(),
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      AppStrings.batches,
                                      style: textTheme.titleMedium,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: _saving ? null : _addBatch,
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 18,
                                    ),
                                    label: const Text(AppStrings.addBatch),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              for (final batch in _batches)
                                Padding(
                                  key: batch.key,
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.md,
                                  ),
                                  child: _batchRow(batch),
                                ),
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

  Widget _extraField() {
    return switch (_unit) {
      MedicineOptions.strip => AppTextField(
        controller: _tabletsPerStrip,
        label: AppStrings.tabletsPerStrip,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        validator: _positiveInt,
        enabled: !_saving,
      ),
      MedicineOptions.box => AppTextField(
        controller: _piecesPerBox,
        label: AppStrings.piecesPerBox,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        validator: _optionalPositiveInt,
        enabled: !_saving,
      ),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _pair(Widget left, Widget right) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: AppSpacing.lg),
        Expanded(child: right),
      ],
    );
  }

  Widget _batchRow(_BatchFields batch) {
    const gap = SizedBox(width: AppSpacing.md);
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: AppTextField(
            controller: batch.number,
            label: AppStrings.batchNumber,
            enabled: !_saving,
          ),
        ),
        gap,
        Expanded(
          flex: 3,
          child: AppTextField(
            controller: batch.expiryText,
            label: AppStrings.expiryDate,
            icon: Icons.calendar_today_outlined,
            readOnly: true,
            onTap: _saving ? null : () => _pickDate(batch),
            validator: _required,
          ),
        ),
        gap,
        Expanded(
          flex: 3,
          child: AppTextField(
            controller: batch.purchase,
            label: AppStrings.purchasePrice,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: decimal,
            validator: _price,
            enabled: !_saving,
          ),
        ),
        gap,
        Expanded(
          flex: 3,
          child: AppTextField(
            controller: batch.sale,
            label: AppStrings.salePrice,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: decimal,
            validator: _price,
            enabled: !_saving,
          ),
        ),
        gap,
        Expanded(
          flex: 2,
          child: AppTextField(
            controller: batch.quantity,
            label: _unit == null
                ? AppStrings.quantity
                : '${tr(AppStrings.quantity)} (${tr(_unit!)})',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: _nonNegativeInt,
            enabled: !_saving,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: IconActionButton(
            icon: Icons.delete_outline_rounded,
            tooltip: AppStrings.removeBatch,
            color: AppColors.error,
            onPressed: () => _removeBatch(batch),
          ),
        ),
      ],
    );
  }
}

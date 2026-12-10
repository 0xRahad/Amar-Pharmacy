import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/localization/translator.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/app_database.dart';
import '../../../shared/widgets/app_date_picker.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../shared/widgets/app_text_field.dart';

class PartyPaymentResult {
  const PartyPaymentResult({
    required this.amount,
    required this.paidAt,
    this.note,
  });

  final int amount;
  final DateTime paidAt;
  final String? note;
}

Future<PartyPaymentResult?> showPartyPaymentDialog(
  BuildContext context, {
  required PartyType type,
  required int due,
}) {
  return showDialog<PartyPaymentResult>(
    context: context,
    builder: (_) => _PartyPaymentDialog(type: type, due: due),
  );
}

class _PartyPaymentDialog extends StatefulWidget {
  const _PartyPaymentDialog({required this.type, required this.due});

  final PartyType type;
  final int due;

  @override
  State<_PartyPaymentDialog> createState() => _PartyPaymentDialogState();
}

class _PartyPaymentDialogState extends State<_PartyPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late final TextEditingController _dateText;
  DateTime _date = DateTime.now();
  bool _submitting = false;

  bool get _isCustomer => widget.type == PartyType.customer;

  @override
  void initState() {
    super.initState();
    _dateText = TextEditingController(text: AppFormat.date.format(_date));
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _dateText.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final amount = Money.parse(value ?? '');
    if (amount == null || amount <= 0) return AppStrings.invalidNumber;
    if (amount > widget.due) return AppStrings.amountTooHigh;
    return null;
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context,
      initialDate: _date,
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _date = picked;
      _dateText.text = AppFormat.date.format(picked);
    });
  }

  void _useFullDue() {
    _amount.text = Money.edit(widget.due);
  }

  void _submit() {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    final note = _note.text.trim();
    Navigator.of(context).pop(
      PartyPaymentResult(
        amount: Money.parse(_amount.text)!,
        paidAt: _date,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    final dueLabel = widget.type == PartyType.customer
        ? AppStrings.outstandingDue
        : AppStrings.outstandingPayable;

    return AlertDialog(
      title: Text(
        _isCustomer ? AppStrings.collectPayment : AppStrings.recordPayment,
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${tr(dueLabel)}: ${Money.format(widget.due)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  controller: _amount,
                  label: AppStrings.paymentAmount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: decimal,
                  validator: _validateAmount,
                  textInputAction: TextInputAction.next,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _useFullDue,
                    child: const Text(AppStrings.useFullDue),
                  ),
                ),
                AppTextField(
                  controller: _dateText,
                  label: AppStrings.paymentDate,
                  icon: Icons.calendar_today_outlined,
                  readOnly: true,
                  onTap: _pickDate,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  controller: _note,
                  label: AppStrings.noteOptional,
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        ElevatedButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_isCustomer ? AppStrings.collect : AppStrings.pay),
        ),
      ],
    );
  }
}

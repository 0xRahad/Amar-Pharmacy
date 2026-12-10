import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/localization/translator.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/app_database.dart';
import '../../../data/models/account_models.dart';
import '../../../data/providers.dart';
import '../../../shared/widgets/account_dropdown.dart';
import '../../../shared/widgets/app_date_picker.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../shared/widgets/app_text_field.dart';

class PartyPaymentResult {
  const PartyPaymentResult({
    required this.amount,
    required this.paidAt,
    this.note,
    this.accountId,
  });

  final int amount;
  final DateTime paidAt;
  final String? note;
  final int? accountId;
}

Future<PartyPaymentResult?> showPartyPaymentDialog(
  BuildContext context, {
  required PartyType type,
  required int due,
  required List<Account> accounts,
  int? initialAccountId,
}) {
  return showDialog<PartyPaymentResult>(
    context: context,
    builder: (_) => _PartyPaymentDialog(
      type: type,
      due: due,
      accounts: accounts,
      initialAccountId: initialAccountId,
    ),
  );
}

class _PartyPaymentDialog extends ConsumerStatefulWidget {
  const _PartyPaymentDialog({
    required this.type,
    required this.due,
    required this.accounts,
    this.initialAccountId,
  });

  final PartyType type;
  final int due;
  final List<Account> accounts;
  final int? initialAccountId;

  @override
  ConsumerState<_PartyPaymentDialog> createState() =>
      _PartyPaymentDialogState();
}

class _PartyPaymentDialogState extends ConsumerState<_PartyPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late final TextEditingController _dateText;
  late int? _accountId;
  DateTime _date = DateTime.now();
  bool _submitting = false;

  bool get _isCustomer => widget.type == PartyType.customer;

  @override
  void initState() {
    super.initState();
    _accountId = widget.initialAccountId ?? defaultAccountId(widget.accounts);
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

  DateTime? get _startDate {
    if (widget.accounts.isEmpty) return null;
    final earliest = widget.accounts
        .map((account) => account.createdAt)
        .reduce((left, right) => left.isBefore(right) ? left : right);
    return DateTime(earliest.year, earliest.month, earliest.day);
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context,
      initialDate: _date,
      firstDate: _startDate,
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
        accountId: _accountId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    final dueLabel = widget.type == PartyType.customer
        ? AppStrings.outstandingDue
        : AppStrings.outstandingPayable;
    final balance = widget.type == PartyType.supplier && _accountId != null
        ? ref.watch(accountBalanceProvider(_accountId!)).value
        : null;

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
                AccountDropdown(
                  accounts: widget.accounts,
                  value: _accountId,
                  onChanged: (id) => setState(() => _accountId = id),
                ),
                if (balance != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${tr(AppStrings.availableBalance)}: ${Money.format(balance)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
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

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

Future<bool?> showMoneyDialog(
  BuildContext context, {
  required bool withdraw,
  required List<Account> accounts,
  int? initialAccountId,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => _MoneyDialog(
      withdraw: withdraw,
      accounts: accounts,
      initialAccountId: initialAccountId,
    ),
  );
}

class _MoneyDialog extends ConsumerStatefulWidget {
  const _MoneyDialog({
    required this.withdraw,
    required this.accounts,
    this.initialAccountId,
  });

  final bool withdraw;
  final List<Account> accounts;
  final int? initialAccountId;

  @override
  ConsumerState<_MoneyDialog> createState() => _MoneyDialogState();
}

class _MoneyDialogState extends ConsumerState<_MoneyDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late final TextEditingController _dateText;
  late int? _accountId;
  DateTime _date = DateTime.now();
  bool _saving = false;
  String? _error;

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
    return amount == null || amount <= 0 ? AppStrings.invalidNumber : null;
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

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    if (_accountId == null) {
      setState(() => _error = AppStrings.invalidAccount);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final note = _note.text.trim();
    try {
      final repository = ref.read(accountsRepositoryProvider);
      final amount = Money.parse(_amount.text)!;
      if (widget.withdraw) {
        await repository.withdraw(
          accountId: _accountId!,
          amount: amount,
          occurredAt: _date,
          note: note.isEmpty ? null : note,
        );
      } else {
        await repository.deposit(
          accountId: _accountId!,
          amount: amount,
          occurredAt: _date,
          note: note.isEmpty ? null : note,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on TransactionBeforeStartException {
      setState(() {
        _saving = false;
        _error = AppStrings.transactionBeforeStart;
      });
    } on InsufficientBalanceException catch (error) {
      setState(() {
        _saving = false;
        _error = tr(AppStrings.insufficientBalance)
            .replaceFirst('%s', tr(error.accountName));
      });
    } catch (_) {
      setState(() {
        _saving = false;
        _error = AppStrings.saveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    final balance = _accountId == null
        ? null
        : ref.watch(accountBalanceProvider(_accountId!)).value;

    return AlertDialog(
      title: Text(
        widget.withdraw ? AppStrings.withdrawMoney : AppStrings.addMoney,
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
                  controller: _amount,
                  label: AppStrings.paymentAmount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: decimal,
                  validator: _validateAmount,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  controller: _dateText,
                  label: AppStrings.date,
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
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _error!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _submit,
          child: const Text(AppStrings.save),
        ),
      ],
    );
  }
}

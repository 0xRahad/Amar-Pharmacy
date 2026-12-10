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
import '../../../shared/widgets/app_dropdown_field.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/icon_action_button.dart';
import '../providers/accounts_provider.dart';

Future<bool?> showExpenseDialog(
  BuildContext context, {
  ExpenseRecord? existing,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => _ExpenseDialog(existing: existing),
  );
}

class _ExpenseDialog extends ConsumerStatefulWidget {
  const _ExpenseDialog({this.existing});

  final ExpenseRecord? existing;

  @override
  ConsumerState<_ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends ConsumerState<_ExpenseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late final TextEditingController _dateText;
  late DateTime _date;
  int? _categoryId;
  int? _accountId;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final record = widget.existing;
    _amount.text = record == null ? '' : Money.edit(record.expense.amount);
    _note.text = record?.expense.note ?? '';
    _date = record?.expense.spentAt ?? DateTime.now();
    _dateText = TextEditingController(text: AppFormat.date.format(_date));
    _categoryId = record?.expense.categoryId;
    _accountId = record?.expense.accountId;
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

  Future<void> _addCategory() async {
    final name = await showAddCategoryDialog(context);
    if (name == null || !mounted) return;
    try {
      final id = await ref.read(expenseRepositoryProvider).addCategory(name);
      if (!mounted) return;
      setState(() => _categoryId = id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = AppStrings.expenseFailed);
    }
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    final categories =
        ref.read(expenseCategoriesProvider).value ?? const <ExpenseCategory>[];
    final categoryId = _categoryId ?? categories.firstOrNull?.id;
    final accountId = _accountId ?? defaultAccountId(accounts);
    if (categoryId == null || accountId == null) {
      setState(() => _error = AppStrings.fieldRequired);
      return;
    }
    final amount = Money.parse(_amount.text);
    if (amount == null || amount <= 0) return;
    final note = _note.text.trim();

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repository = ref.read(expenseRepositoryProvider);
      final input = ExpenseInput(
        categoryId: categoryId,
        accountId: accountId,
        amount: amount,
        spentAt: _date,
        note: note.isEmpty ? null : note,
      );
      if (_isEdit) {
        await repository.correctExpense(widget.existing!.expense.id, input);
      } else {
        await repository.addExpense(input);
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
    } on InvalidExpenseException {
      setState(() {
        _saving = false;
        _error = AppStrings.expenseFailed;
      });
    } catch (_) {
      setState(() {
        _saving = false;
        _error = AppStrings.expenseFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    final categories =
        ref.watch(expenseCategoriesProvider).value ?? const <ExpenseCategory>[];
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final categoryId = _categoryId ?? categories.firstOrNull?.id;
    final accountId = _accountId ?? defaultAccountId(accounts);
    final category = categories
        .where((item) => item.id == categoryId)
        .firstOrNull;
    final categoryNames = [for (final item in categories) item.name];
    final balance = accountId == null
        ? null
        : ref.watch(accountBalanceProvider(accountId)).value;

    return AlertDialog(
      title: Text(_isEdit ? AppStrings.editExpense : AppStrings.addExpense),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppDropdownField(
                        key: ValueKey(categoryId),
                        label: AppStrings.expenseCategory,
                        items: categoryNames,
                        value: category?.name,
                        onChanged: (name) => setState(() {
                          _categoryId = categories
                              .where((item) => item.name == name)
                              .firstOrNull
                              ?.id;
                        }),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    IconActionButton(
                      icon: Icons.add_rounded,
                      tooltip: AppStrings.newCategory,
                      size: 48,
                      onPressed: _addCategory,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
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
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  controller: _amount,
                  label: AppStrings.paymentAmount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: decimal,
                  validator: _validateAmount,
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

Future<String?> showAddCategoryDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (_) => const _AddCategoryDialog(),
  );
}

class _AddCategoryDialog extends StatefulWidget {
  const _AddCategoryDialog();

  @override
  State<_AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<_AddCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    return (value?.trim().isEmpty ?? true) ? AppStrings.fieldRequired : null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_name.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.newCategory),
      content: SizedBox(
        width: 360,
        child: Form(
          key: _formKey,
          child: AppTextField(
            controller: _name,
            label: AppStrings.categoryName,
            validator: _validate,
            onSubmitted: (_) => _submit(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        ElevatedButton(onPressed: _submit, child: const Text(AppStrings.save)),
      ],
    );
  }
}

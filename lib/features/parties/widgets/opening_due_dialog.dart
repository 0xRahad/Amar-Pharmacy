import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../shared/widgets/app_text_field.dart';

Future<int?> showOpeningDueDialog(
  BuildContext context, {
  int? initialAmount,
  bool correct = false,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) =>
        _OpeningDueDialog(initialAmount: initialAmount, correct: correct),
  );
}

class _OpeningDueDialog extends StatefulWidget {
  const _OpeningDueDialog({this.initialAmount, this.correct = false});

  final int? initialAmount;
  final bool correct;

  @override
  State<_OpeningDueDialog> createState() => _OpeningDueDialogState();
}

class _OpeningDueDialogState extends State<_OpeningDueDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(
      text: widget.initialAmount == null
          ? ''
          : Money.edit(widget.initialAmount!),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final amount = Money.parse(value ?? '');
    if (amount == null) return AppStrings.invalidNumber;
    if (!widget.correct && amount <= 0) return AppStrings.invalidNumber;
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(Money.parse(_amount.text));
  }

  @override
  Widget build(BuildContext context) {
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];

    return AlertDialog(
      title: Text(
        widget.correct
            ? AppStrings.correctOpeningDue
            : AppStrings.addOpeningDue,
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
                  widget.correct
                      ? AppStrings.correctOpeningDueHint
                      : AppStrings.openingDueHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  controller: _amount,
                  label: AppStrings.openingDueAmount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: decimal,
                  validator: _validateAmount,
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
        ElevatedButton(onPressed: _submit, child: const Text(AppStrings.save)),
      ],
    );
  }
}

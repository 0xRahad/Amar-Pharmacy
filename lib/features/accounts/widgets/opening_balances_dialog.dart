import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/localization/translator.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/app_database.dart';
import '../../../data/models/account_models.dart';
import '../../../data/providers.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../shared/widgets/app_text_field.dart';

Future<bool?> showOpeningBalancesDialog(
  BuildContext context, {
  required List<Account> accounts,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => _OpeningBalancesDialog(accounts: accounts),
  );
}

class _OpeningBalancesDialog extends ConsumerStatefulWidget {
  const _OpeningBalancesDialog({required this.accounts});

  final List<Account> accounts;

  @override
  ConsumerState<_OpeningBalancesDialog> createState() =>
      _OpeningBalancesDialogState();
}

class _OpeningBalancesDialogState
    extends ConsumerState<_OpeningBalancesDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controllers = <int, TextEditingController>{};
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final account in widget.accounts) {
      _controllers[account.id] = TextEditingController(
        text: Money.edit(account.openingBalance),
      );
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final amount = Money.parse(value ?? '');
    return amount == null ? AppStrings.invalidNumber : null;
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final balances = <int, int>{
      for (final account in widget.accounts)
        account.id: Money.parse(_controllers[account.id]!.text)!,
    };
    try {
      await ref.read(accountsRepositoryProvider).setOpeningBalances(balances);
      if (mounted) Navigator.of(context).pop(true);
    } on OpeningBalanceTooLowException catch (error) {
      setState(() {
        _saving = false;
        _error = tr(AppStrings.openingBalanceTooLow)
            .replaceFirst('%s', tr(error.accountName));
      });
    } on InvalidAmountException {
      setState(() {
        _saving = false;
        _error = AppStrings.invalidNumber;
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

    return AlertDialog(
      title: const Text(AppStrings.setOpeningBalances),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final account in widget.accounts) ...[
                  AppTextField(
                    controller: _controllers[account.id]!,
                    label: account.name,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: decimal,
                    validator: _validateAmount,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (_error != null)
                  Text(
                    _error!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.error),
                  ),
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

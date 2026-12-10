import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/localization/translator.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/app_database.dart';
import '../../../data/models/account_models.dart';
import '../../../data/providers.dart';
import '../../../shared/widgets/account_dropdown.dart';
import '../../../shared/widgets/app_text.dart';

Future<int?> showAccountPickerDialog(
  BuildContext context, {
  required String title,
  required String message,
  required List<Account> accounts,
  required String confirmLabel,
  int? initialAccountId,
}) {
  if (accounts.isEmpty) return Future<int?>.value();
  return showDialog<int>(
    context: context,
    builder: (_) => _AccountPickerDialog(
      title: title,
      message: message,
      accounts: accounts,
      confirmLabel: confirmLabel,
      initialAccountId: initialAccountId,
    ),
  );
}

class _AccountPickerDialog extends ConsumerStatefulWidget {
  const _AccountPickerDialog({
    required this.title,
    required this.message,
    required this.accounts,
    required this.confirmLabel,
    this.initialAccountId,
  });

  final String title;
  final String message;
  final List<Account> accounts;
  final String confirmLabel;
  final int? initialAccountId;

  @override
  ConsumerState<_AccountPickerDialog> createState() =>
      _AccountPickerDialogState();
}

class _AccountPickerDialogState extends ConsumerState<_AccountPickerDialog> {
  late int? _accountId;

  @override
  void initState() {
    super.initState();
    _accountId = widget.initialAccountId ?? defaultAccountId(widget.accounts);
  }

  @override
  Widget build(BuildContext context) {
    final balance = _accountId == null
        ? null
        : ref.watch(accountBalanceProvider(_accountId!)).value;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.message, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.lg),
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
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        ElevatedButton(
          onPressed: _accountId == null
              ? null
              : () => Navigator.of(context).pop(_accountId),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

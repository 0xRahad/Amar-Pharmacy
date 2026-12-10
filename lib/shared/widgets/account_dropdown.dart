import 'package:material_ui/material_ui.dart';

import '../../core/strings/app_strings.dart';
import '../../data/local/app_database.dart';
import 'app_dropdown_field.dart';

class AccountDropdown extends StatelessWidget {
  const AccountDropdown({
    super.key,
    required this.accounts,
    required this.value,
    required this.onChanged,
    this.label = AppStrings.paymentAccount,
  });

  final List<Account> accounts;
  final int? value;
  final ValueChanged<int?> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final selected = accounts
        .where((account) => account.id == value)
        .firstOrNull;
    return AppDropdownField(
      key: ValueKey(value),
      label: label,
      items: [for (final account in accounts) account.name],
      value: selected?.name,
      onChanged: (name) {
        final account = accounts.where((item) => item.name == name).firstOrNull;
        onChanged(account?.id);
      },
    );
  }
}

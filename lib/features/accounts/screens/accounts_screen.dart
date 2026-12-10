import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_segmented_toggle.dart';
import '../../../shared/widgets/app_text.dart';
import 'accounts_overview_tab.dart';
import 'expenses_tab.dart';
import 'transactions_tab.dart';

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.accounts,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            AppSegmentedToggle(
              options: const [
                AppStrings.overview,
                AppStrings.transactions,
                AppStrings.expenses,
              ],
              selectedIndex: _tab,
              onChanged: (index) => setState(() => _tab = index),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Expanded(
          child: switch (_tab) {
            0 => const AccountsOverviewTab(),
            1 => const TransactionsTab(),
            _ => const ExpensesTab(),
          },
        ),
      ],
    );
  }
}

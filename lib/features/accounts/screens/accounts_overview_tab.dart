import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/localization/translator.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/app_database.dart';
import '../../../data/models/account_models.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../shared/widgets/empty_view.dart';
import '../../../shared/widgets/icon_action_button.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/primary_button.dart';
import '../providers/accounts_provider.dart';
import '../widgets/expense_dialog.dart';
import '../widgets/money_dialog.dart';
import '../widgets/opening_balances_dialog.dart';
import '../widgets/transfer_dialog.dart';

class AccountsOverviewTab extends ConsumerStatefulWidget {
  const AccountsOverviewTab({super.key});

  @override
  ConsumerState<AccountsOverviewTab> createState() =>
      _AccountsOverviewTabState();
}

class _AccountsOverviewTabState extends ConsumerState<AccountsOverviewTab> {
  final _scroll = ScrollController();
  String? _feedback;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _setFeedback(String message) {
    if (!mounted) return;
    setState(() => _feedback = message);
  }

  Future<void> _addMoney(List<Account> accounts) async {
    final result = await showMoneyDialog(
      context,
      withdraw: false,
      accounts: accounts,
    );
    if (result == true) _setFeedback(tr(AppStrings.saved));
  }

  Future<void> _withdrawMoney(List<Account> accounts) async {
    final result = await showMoneyDialog(
      context,
      withdraw: true,
      accounts: accounts,
    );
    if (result == true) _setFeedback(tr(AppStrings.saved));
  }

  Future<void> _transfer(List<Account> accounts) async {
    final result = await showTransferDialog(context, accounts: accounts);
    if (result == true) _setFeedback(tr(AppStrings.saved));
  }

  Future<void> _addExpense() async {
    final result = await showExpenseDialog(context);
    if (result == true) _setFeedback(tr(AppStrings.expenseSaved));
  }

  Future<void> _setOpeningBalances(List<Account> accounts) async {
    final result = await showOpeningBalancesDialog(context, accounts: accounts);
    if (result == true) _setFeedback(tr(AppStrings.saved));
  }

  @override
  Widget build(BuildContext context) {
    return ref
        .watch(accountsOverviewProvider)
        .when(
          loading: () => const LoadingView(),
          error: (_, _) =>
              const EmptyView(message: AppStrings.somethingWentWrong),
          data: (overview) => overview.balances.isEmpty
              ? const EmptyView(message: AppStrings.somethingWentWrong)
              : _content(overview),
        );
  }

  Widget _content(AccountsOverview overview) {
    final accounts = overview.accounts;
    final textTheme = Theme.of(context).textTheme;

    return Scrollbar(
      controller: _scroll,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.only(
          right: AppSpacing.sm,
          bottom: AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _totalCard(overview),
            const SizedBox(height: AppSpacing.lg),
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = AppSpacing.lg;
                final columns = constraints.maxWidth >= 760
                    ? 4
                    : constraints.maxWidth >= 480
                    ? 2
                    : 1;
                final width =
                    (constraints.maxWidth - (columns - 1) * gap) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final item in overview.balances)
                      SizedBox(
                        width: width,
                        height: 86,
                        child: _accountCard(item),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: _metricCard(
                    label: AppStrings.todayReceived,
                    value: Money.format(overview.todayReceived),
                    icon: Icons.south_west_rounded,
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: _metricCard(
                    label: AppStrings.todayPaid,
                    value: Money.format(overview.todayPaid),
                    icon: Icons.north_east_rounded,
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: _metricCard(
                    label: AppStrings.todayExpenses,
                    value: Money.format(overview.todayExpenses),
                    icon: Icons.receipt_long_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.md,
              children: [
                SizedBox(
                  width: 200,
                  child: PrimaryButton(
                    label: AppStrings.addMoney,
                    onPressed: () => _addMoney(accounts),
                    leading: const Icon(Icons.add_rounded, size: 20),
                  ),
                ),
                _actionButton(
                  icon: Icons.north_east_rounded,
                  label: AppStrings.withdrawMoney,
                  onPressed: () => _withdrawMoney(accounts),
                ),
                _actionButton(
                  icon: Icons.receipt_long_outlined,
                  label: AppStrings.addExpense,
                  onPressed: _addExpense,
                ),
                _actionButton(
                  icon: Icons.swap_horiz_rounded,
                  label: AppStrings.transferMoney,
                  onPressed: () => _transfer(accounts),
                ),
              ],
            ),
            if (_feedback != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                _feedback!,
                style: textTheme.bodySmall?.copyWith(color: AppColors.success),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppStrings.openingBalances,
                          style: textTheme.titleMedium,
                        ),
                      ),
                      IconActionButton(
                        icon: Icons.edit_outlined,
                        tooltip: AppStrings.setOpeningBalances,
                        onPressed: () => _setOpeningBalances(accounts),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final item in overview.balances)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.account.name,
                              style: textTheme.bodyMedium,
                            ),
                          ),
                          Text(
                            Money.format(item.account.openingBalance),
                            style: textTheme.titleSmall,
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    '${tr(AppStrings.accountsStartedOn)}: ${AppFormat.date.format(overview.startedAt)}',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    AppStrings.accountingStartHint,
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _totalCard(AccountsOverview overview) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.lime,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              size: 20,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.totalBalance, style: textTheme.bodySmall),
                const SizedBox(height: 2),
                Text(
                  Money.format(overview.totalBalance),
                  style: textTheme.headlineSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountCard(AccountBalance item) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _accountIcon(item.account.kind),
                size: 18,
                color: AppColors.pine,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  item.account.name,
                  style: textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Text(
            Money.format(item.balance),
            style: textTheme.titleLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _metricCard({
    required String label,
    required String value,
    required IconData icon,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      height: 82,
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.pine),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    label,
                    style: textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Text(value, style: textTheme.titleLarge),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: AppSpacing.buttonHeight,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppSpacing.buttonHeight),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }

  IconData _accountIcon(AccountKind kind) {
    return switch (kind) {
      AccountKind.cash => Icons.payments_outlined,
      AccountKind.bkash || AccountKind.nagad => Icons.phone_android_rounded,
      AccountKind.bank => Icons.account_balance_outlined,
    };
  }
}

import 'dart:async';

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
import '../../../data/providers.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/app_dropdown_field.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/app_segmented_toggle.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/empty_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/accounts_provider.dart';
import '../utils/account_period.dart';
import '../utils/ledger_labels.dart';

class TransactionsTab extends ConsumerStatefulWidget {
  const TransactionsTab({super.key});

  @override
  ConsumerState<TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends ConsumerState<TransactionsTab> {
  final _search = TextEditingController();
  final _scroll = ScrollController();

  Timer? _debounce;
  String _query = '';
  AccountPeriod _period = AccountPeriod.month;
  int? _accountId;
  LedgerType? _type;
  String? _feedback;
  bool _feedbackError = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  void _setFeedback(String message, {required bool error}) {
    if (!mounted) return;
    setState(() {
      _feedback = message;
      _feedbackError = error;
    });
  }

  Future<void> _cancel(LedgerRow row) async {
    final confirmed = await showConfirmDialog(
      context,
      title: AppStrings.cancelTransaction,
      message: AppStrings.cancelTransactionMessage,
      confirmLabel: AppStrings.cancelTransaction,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref
          .read(accountsRepositoryProvider)
          .cancelLedgerTransaction(row.entry);
      _setFeedback(tr(AppStrings.transactionCancelled), error: false);
    } on InsufficientBalanceException catch (error) {
      _setFeedback(
        tr(AppStrings.insufficientBalance)
            .replaceFirst('%s', tr(error.accountName)),
        error: true,
      );
    } on AlreadyReversedException {
      _setFeedback(tr(AppStrings.alreadyCancelled), error: true);
    } on InvalidCorrectionException {
      _setFeedback(tr(AppStrings.somethingWentWrong), error: true);
    } catch (_) {
      _setFeedback(tr(AppStrings.somethingWentWrong), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final (from, to) = accountPeriodRange(_period);
    final rows = ref.watch(
      ledgerProvider((
        from: from,
        to: to,
        accountId: _accountId,
        type: _type,
        search: _query,
      )),
    );
    final selectedAccount = accounts
        .where((account) => account.id == _accountId)
        .firstOrNull;
    final accountItems = [
      AppStrings.allAccounts,
      for (final account in accounts) account.name,
    ];
    final typeItems = [
      AppStrings.allTypes,
      for (final type in LedgerType.values) ledgerTypeLabel(type),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.md,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppSegmentedToggle(
              options: accountPeriodLabels,
              selectedIndex: _period.index,
              onChanged: (index) =>
                  setState(() => _period = AccountPeriod.values[index]),
            ),
            SizedBox(
              width: 190,
              child: AppDropdownField(
                label: AppStrings.account,
                items: accountItems,
                value: selectedAccount?.name ?? AppStrings.allAccounts,
                onChanged: (name) => setState(() {
                  _accountId = name == AppStrings.allAccounts
                      ? null
                      : accounts
                            .where((account) => account.name == name)
                            .firstOrNull
                            ?.id;
                }),
              ),
            ),
            SizedBox(
              width: 190,
              child: AppDropdownField(
                label: AppStrings.type,
                items: typeItems,
                value: _type == null
                    ? AppStrings.allTypes
                    : ledgerTypeLabel(_type!),
                onChanged: (label) => setState(() {
                  _type = label == AppStrings.allTypes
                      ? null
                      : LedgerType.values
                            .where((type) => ledgerTypeLabel(type) == label)
                            .firstOrNull;
                }),
              ),
            ),
            SizedBox(
              width: 260,
              child: AppSearchField(
                controller: _search,
                hintText: AppStrings.searchTransactions,
                bordered: true,
                onChanged: _onSearch,
              ),
            ),
          ],
        ),
        if (_feedback != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            _feedback!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: _feedbackError ? AppColors.error : AppColors.success,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Expanded(
          child: rows.when(
            loading: () => const LoadingView(),
            error: (_, _) =>
                const EmptyView(message: AppStrings.somethingWentWrong),
            data: (items) {
              if (items.isEmpty) {
                return const EmptyView(message: AppStrings.noTransactions);
              }
              return Padding(
                padding: const EdgeInsets.only(
                  right: AppSpacing.sm,
                  bottom: AppSpacing.xl,
                ),
                child: AppDataTable(
                  controller: _scroll,
                  actionsWidth: 120,
                  columns: const [
                    AppTableColumn(label: AppStrings.date, flex: 2),
                    AppTableColumn(label: AppStrings.description, flex: 4),
                    AppTableColumn(label: AppStrings.type, flex: 2),
                    AppTableColumn(label: AppStrings.account, flex: 2),
                    AppTableColumn(label: AppStrings.received, flex: 2),
                    AppTableColumn(label: AppStrings.paid, flex: 2),
                    AppTableColumn(label: AppStrings.reference, flex: 2),
                  ],
                  itemCount: items.length,
                  rowBuilder: (index) {
                    final row = items[index];
                    final entry = row.entry;
                    final canCancel =
                        entry.reversalOfId == null &&
                        !row.reversed &&
                        (entry.type == LedgerType.deposit ||
                            entry.type == LedgerType.withdrawal ||
                            entry.type == LedgerType.transfer) &&
                        (entry.type != LedgerType.transfer ||
                            entry.transferGroup != null);
                    return AppTableRowData(
                      cells: [
                        AppFormat.date.format(entry.occurredAt),
                        entry.description,
                        ledgerTypeLabel(entry.type),
                        tr(row.account.name),
                        entry.direction == LedgerDirection.moneyIn
                            ? Money.format(entry.amount)
                            : '—',
                        entry.direction == LedgerDirection.moneyOut
                            ? Money.format(entry.amount)
                            : '—',
                        entry.reference ?? '—',
                      ],
                      status: row.reversed ? AppStrings.cancelled : null,
                      statusTone: StatusBadgeTone.error,
                      actions: canCancel
                          ? [
                              AppTableAction(
                                icon: Icons.undo_rounded,
                                tooltip: AppStrings.cancelTransaction,
                                color: AppColors.error,
                                onPressed: () => _cancel(row),
                              ),
                            ]
                          : const [],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

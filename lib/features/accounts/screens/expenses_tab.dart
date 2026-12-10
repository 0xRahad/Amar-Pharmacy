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
import '../../../shared/widgets/app_segmented_toggle.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/empty_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/accounts_provider.dart';
import '../utils/account_period.dart';
import '../widgets/expense_dialog.dart';

class ExpensesTab extends ConsumerStatefulWidget {
  const ExpensesTab({super.key});

  @override
  ConsumerState<ExpensesTab> createState() => _ExpensesTabState();
}

class _ExpensesTabState extends ConsumerState<ExpensesTab> {
  static const List<AccountPeriod> _periods = [
    AccountPeriod.today,
    AccountPeriod.week,
    AccountPeriod.month,
    AccountPeriod.all,
  ];
  static const List<String> _periodLabels = [
    AppStrings.today,
    AppStrings.last7Days,
    AppStrings.thisMonth,
    AppStrings.allTime,
  ];

  final _scroll = ScrollController();
  int _periodIndex = 2;
  int? _categoryId;
  String? _feedback;
  bool _feedbackError = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _setFeedback(String message, {required bool error}) {
    if (!mounted) return;
    setState(() {
      _feedback = message;
      _feedbackError = error;
    });
  }

  Future<void> _add() async {
    final result = await showExpenseDialog(context);
    if (result == true) _setFeedback(tr(AppStrings.expenseSaved), error: false);
  }

  Future<void> _edit(ExpenseRecord record) async {
    final result = await showExpenseDialog(context, existing: record);
    if (result == true) {
      _setFeedback(tr(AppStrings.expenseUpdated), error: false);
    }
  }

  Future<void> _cancel(ExpenseRecord record) async {
    final confirmed = await showConfirmDialog(
      context,
      title: AppStrings.cancelExpense,
      message: AppStrings.cancelExpenseMessage,
      confirmLabel: AppStrings.cancelExpense,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref
          .read(expenseRepositoryProvider)
          .cancelExpense(record.expense.id);
      _setFeedback(tr(AppStrings.expenseCancelled), error: false);
    } on InvalidExpenseException {
      _setFeedback(tr(AppStrings.expenseFailed), error: true);
    } catch (_) {
      _setFeedback(tr(AppStrings.expenseFailed), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(expenseCategoriesProvider).value ?? const <ExpenseCategory>[];
    final (from, to) = accountPeriodRange(_periods[_periodIndex]);
    final rows = ref.watch(
      expenseListProvider((categoryId: _categoryId, from: from, to: to)),
    );
    final selectedCategory = categories
        .where((category) => category.id == _categoryId)
        .firstOrNull;
    final categoryItems = [
      AppStrings.allCategories,
      for (final category in categories) category.name,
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
              options: _periodLabels,
              selectedIndex: _periodIndex,
              onChanged: (index) => setState(() => _periodIndex = index),
            ),
            SizedBox(
              width: 220,
              child: AppDropdownField(
                label: AppStrings.expenseCategory,
                items: categoryItems,
                value: selectedCategory?.name ?? AppStrings.allCategories,
                onChanged: (name) => setState(() {
                  _categoryId = name == AppStrings.allCategories
                      ? null
                      : categories
                            .where((category) => category.name == name)
                            .firstOrNull
                            ?.id;
                }),
              ),
            ),
            SizedBox(
              width: 190,
              child: PrimaryButton(
                label: AppStrings.addExpense,
                onPressed: _add,
                leading: const Icon(Icons.add_rounded, size: 20),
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
                return const EmptyView(message: AppStrings.noExpenses);
              }
              return Padding(
                padding: const EdgeInsets.only(
                  right: AppSpacing.sm,
                  bottom: AppSpacing.xl,
                ),
                child: AppDataTable(
                  controller: _scroll,
                  actionsWidth: 220,
                  columns: const [
                    AppTableColumn(label: AppStrings.date, flex: 2),
                    AppTableColumn(label: AppStrings.expenseCategory, flex: 3),
                    AppTableColumn(label: AppStrings.account, flex: 2),
                    AppTableColumn(label: AppStrings.paymentAmount, flex: 2),
                    AppTableColumn(label: AppStrings.note, flex: 3),
                  ],
                  itemCount: items.length,
                  rowBuilder: (index) {
                    final record = items[index];
                    final expense = record.expense;
                    final active = expense.status == ExpenseStatus.active;
                    return AppTableRowData(
                      cells: [
                        AppFormat.date.format(expense.spentAt),
                        record.category.name,
                        record.account.name,
                        Money.format(expense.amount),
                        expense.note ?? '—',
                      ],
                      status: active ? AppStrings.active : AppStrings.cancelled,
                      statusTone: active
                          ? StatusBadgeTone.success
                          : StatusBadgeTone.error,
                      actions: active
                          ? [
                              AppTableAction(
                                icon: Icons.edit_outlined,
                                tooltip: AppStrings.edit,
                                onPressed: () => _edit(record),
                              ),
                              AppTableAction(
                                icon: Icons.cancel_outlined,
                                tooltip: AppStrings.cancelExpense,
                                color: AppColors.error,
                                onPressed: () => _cancel(record),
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

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/money.dart';
import '../../../data/models/purchase_models.dart';
import '../../../data/providers.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/empty_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/purchase_provider.dart';
import 'purchase_form_screen.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../core/localization/translator.dart';

class PurchasesScreen extends ConsumerStatefulWidget {
  const PurchasesScreen({super.key});

  @override
  ConsumerState<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends ConsumerState<PurchasesScreen> {
  static const double _buttonWidth = 240;
  static const double _actionsWidth = 160;

  final ScrollController _scroll = ScrollController();
  bool _formOpen = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _setForm(bool open) => setState(() => _formOpen = open);

  Future<void> _markPaid(PurchaseSummary summary) async {
    final confirmed = await showConfirmDialog(
      context,
      title: AppStrings.markPaid,
      message: tr(AppStrings.markPaidMessage)
          .replaceFirst('%s', Money.edit(summary.due)),
      confirmLabel: AppStrings.markPaid,
      danger: false,
    );
    if (!confirmed) return;
    await ref.read(purchaseRepositoryProvider).markPaid(summary.purchase.id);
  }

  AppTableRowData _row(PurchaseSummary summary) {
    final purchase = summary.purchase;
    final due = summary.due;
    return AppTableRowData(
      cells: [
        AppFormat.date.format(purchase.purchasedAt),
        summary.supplierName ?? AppStrings.walkIn,
        Money.edit(purchase.totalAmount),
        Money.edit(purchase.paidAmount),
        Money.edit(due),
      ],
      status: due > 0 ? AppStrings.due : AppStrings.paid,
      statusTone: due > 0 ? StatusBadgeTone.warning : StatusBadgeTone.success,
      actions: [
        if (due > 0)
          AppTableAction(
            icon: Icons.price_check_rounded,
            tooltip: AppStrings.markPaid,
            onPressed: () => _markPaid(summary),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.normal,
      switchInCurve: AppMotion.emphasized,
      child: _formOpen
          ? PurchaseFormScreen(onClose: () => _setForm(false))
          : _list(context),
    );
  }

  Widget _list(BuildContext context) {
    final purchases = ref.watch(purchasesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.purchases,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            SizedBox(
              width: _buttonWidth,
              child: PrimaryButton(
                label: AppStrings.newPurchase,
                onPressed: () => _setForm(true),
                leading: const Icon(Icons.add_rounded, size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Expanded(
          child: purchases.when(
            loading: () => const LoadingView(),
            error: (_, _) =>
                const EmptyView(message: AppStrings.somethingWentWrong),
            data: (items) {
              if (items.isEmpty) {
                return const EmptyView(message: AppStrings.noPurchases);
              }
              return Scrollbar(
                controller: _scroll,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.only(
                    right: AppSpacing.sm,
                    bottom: AppSpacing.xl,
                  ),
                  child: AppDataTable(
                    actionsWidth: _actionsWidth,
                    columns: const [
                      AppTableColumn(label: AppStrings.date, flex: 2),
                      AppTableColumn(label: AppStrings.supplier, flex: 3),
                      AppTableColumn(label: AppStrings.total, flex: 2),
                      AppTableColumn(label: AppStrings.paid, flex: 2),
                      AppTableColumn(label: AppStrings.due, flex: 2),
                    ],
                    rows: items.map(_row).toList(),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

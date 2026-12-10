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
import '../../../data/models/party_models.dart';
import '../../../data/providers.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/empty_view.dart';
import '../../../shared/widgets/icon_action_button.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../home/providers/dashboard_provider.dart';
import '../../reports/providers/report_provider.dart';
import '../../accounts/widgets/account_picker_dialog.dart';
import '../providers/party_provider.dart';
import '../widgets/opening_due_dialog.dart';
import '../widgets/party_form_dialog.dart';
import '../widgets/party_payment_dialog.dart';

class PartyDetailScreen extends ConsumerStatefulWidget {
  const PartyDetailScreen({
    super.key,
    required this.partyId,
    required this.type,
    required this.onBack,
  });

  final int partyId;
  final PartyType type;
  final VoidCallback onBack;

  @override
  ConsumerState<PartyDetailScreen> createState() => _PartyDetailScreenState();
}

class _PartyDetailScreenState extends ConsumerState<PartyDetailScreen> {
  final _scroll = ScrollController();

  bool _processing = false;
  String? _feedback;
  bool _feedbackError = false;

  bool get _isCustomer => widget.type == PartyType.customer;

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

  void _refresh() {
    ref.invalidate(partyDetailProvider(widget.partyId));
    ref.invalidate(dashboardProvider);
    ref.invalidate(reportDuesProvider);
  }

  Future<void> _edit(PartyDetail detail) async {
    final names = await ref.read(partyRepositoryProvider).names(widget.type);
    if (!mounted) return;
    final result = await showPartyFormDialog(
      context,
      type: widget.type,
      existingNames: names,
      existing: detail.party,
    );
    if (result == null || !mounted) return;

    try {
      await ref
          .read(partyRepositoryProvider)
          .update(
            detail.party.id,
            name: result.name,
            phone: result.phone,
            address: result.address,
            contactName: result.contactName,
            contactPhone: result.contactPhone,
          );
      if (!mounted) return;
      ref.invalidate(partyDetailProvider(widget.partyId));
    } catch (_) {
      if (!mounted) return;
      await showMessageDialog(
        context,
        title: AppStrings.somethingWentWrong,
        message: AppStrings.saveFailed,
      );
    }
  }

  Future<void> _delete(PartyDetail detail) async {
    final confirmed = await showConfirmDialog(
      context,
      title: _isCustomer
          ? AppStrings.deleteCustomer
          : AppStrings.deleteSupplier,
      message: _isCustomer
          ? AppStrings.deleteCustomerMessage
          : AppStrings.deleteSupplierMessage,
      confirmLabel: AppStrings.delete,
    );
    if (!confirmed || !mounted) return;

    try {
      await ref.read(partyRepositoryProvider).delete(detail.party.id);
      if (!mounted) return;
      ref.invalidate(dashboardProvider);
      ref.invalidate(reportDuesProvider);
      widget.onBack();
    } on PartyInUseException {
      if (!mounted) return;
      await showMessageDialog(
        context,
        title: _isCustomer
            ? AppStrings.deleteCustomer
            : AppStrings.deleteSupplier,
        message: _isCustomer
            ? AppStrings.customerInUse
            : AppStrings.supplierInUse,
      );
    } catch (_) {
      if (!mounted) return;
      await showMessageDialog(
        context,
        title: AppStrings.somethingWentWrong,
        message: AppStrings.deleteFailed,
      );
    }
  }

  Future<void> _collect(PartyDetail detail) async {
    if (_processing) return;
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    final result = await showPartyPaymentDialog(
      context,
      type: widget.type,
      due: detail.party.dueAmount,
      accounts: accounts,
    );
    if (result == null || !mounted) return;

    setState(() {
      _processing = true;
      _feedback = null;
    });
    try {
      await ref
          .read(partyRepositoryProvider)
          .recordPayment(
            PartyPaymentInput(
              partyId: detail.party.id,
              amount: result.amount,
              paidAt: result.paidAt,
              note: result.note,
              accountId: result.accountId,
            ),
          );
      if (!mounted) return;
      _refresh();
      _setFeedback(tr(AppStrings.paymentSaved), error: false);
    } on TransactionBeforeStartException {
      _setFeedback(tr(AppStrings.transactionBeforeStart), error: true);
    } on OverpaymentException {
      _setFeedback(tr(AppStrings.amountTooHigh), error: true);
    } on InvalidPaymentException {
      _setFeedback(tr(AppStrings.invalidNumber), error: true);
    } catch (_) {
      _setFeedback(tr(AppStrings.paymentFailed), error: true);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _addOpeningDue(PartyDetail detail) async {
    if (_processing) return;
    final amount = await showOpeningDueDialog(context);
    if (amount == null || !mounted) return;

    setState(() {
      _processing = true;
      _feedback = null;
    });
    try {
      await ref
          .read(partyRepositoryProvider)
          .addOpeningDue(detail.party.id, amount);
      if (!mounted) return;
      _refresh();
      _setFeedback(tr(AppStrings.openingDueSaved), error: false);
    } on InvalidPaymentException {
      _setFeedback(tr(AppStrings.invalidNumber), error: true);
    } catch (_) {
      _setFeedback(tr(AppStrings.saveFailed), error: true);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _correctOpeningDue(PartyDetail detail) async {
    if (_processing) return;
    final amount = await showOpeningDueDialog(
      context,
      initialAmount: detail.party.openingDue,
      correct: true,
    );
    if (amount == null || !mounted) return;

    setState(() {
      _processing = true;
      _feedback = null;
    });
    try {
      await ref
          .read(partyRepositoryProvider)
          .correctOpeningDue(detail.party.id, amount);
      if (!mounted) return;
      _refresh();
      _setFeedback(tr(AppStrings.openingDueUpdated), error: false);
    } on InvalidPaymentException {
      _setFeedback(tr(AppStrings.invalidNumber), error: true);
    } catch (_) {
      _setFeedback(tr(AppStrings.saveFailed), error: true);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _markPaid(PartyPurchase item) async {
    if (_processing || item.due <= 0) return;
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    final accountId = await showAccountPickerDialog(
      context,
      title: AppStrings.markPaid,
      message: tr(AppStrings.markPaidMessage)
          .replaceFirst('%s', Money.edit(item.due)),
      accounts: accounts,
      confirmLabel: AppStrings.markPaid,
    );
    if (accountId == null || !mounted) return;

    setState(() {
      _processing = true;
      _feedback = null;
    });
    try {
      await ref
          .read(partyRepositoryProvider)
          .recordPayment(
            PartyPaymentInput(
              partyId: widget.partyId,
              amount: item.due,
              paidAt: DateTime.now(),
              purchaseId: item.purchase.id,
              accountId: accountId,
            ),
          );
      if (!mounted) return;
      _refresh();
      _setFeedback(tr(AppStrings.paymentSaved), error: false);
    } on OverpaymentException {
      _setFeedback(tr(AppStrings.amountTooHigh), error: true);
    } on InvalidPaymentException {
      _setFeedback(tr(AppStrings.invalidNumber), error: true);
    } catch (_) {
      _setFeedback(tr(AppStrings.paymentFailed), error: true);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  bool _isOverdue(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    return target.isBefore(today);
  }

  (String, StatusBadgeTone) _paymentStatus(int total, int paid) {
    final due = total - paid;
    if (due <= 0) return (AppStrings.paid, StatusBadgeTone.success);
    if (paid <= 0) return (AppStrings.due, StatusBadgeTone.error);
    return (AppStrings.partial, StatusBadgeTone.warning);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(accountsProvider);
    return ref
        .watch(partyDetailProvider(widget.partyId))
        .when(
          loading: () => const LoadingView(),
          error: (_, _) =>
              const EmptyView(message: AppStrings.somethingWentWrong),
          data: (detail) => detail == null
              ? const EmptyView(message: AppStrings.noData)
              : _content(detail),
        );
  }

  Widget _content(PartyDetail detail) {
    final dueInvoices = _isCustomer
        ? <PartyPurchase>[]
        : (detail.purchases
              .where((item) => item.due > 0 && item.purchase.dueDate != null)
              .toList()
            ..sort(
              (a, b) => a.purchase.dueDate!.compareTo(b.purchase.dueDate!),
            ));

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
            _header(detail),
            const SizedBox(height: AppSpacing.lg),
            _info(detail),
            const SizedBox(height: AppSpacing.lg),
            _actions(detail),
            if (_feedback != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _feedback!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _feedbackError ? AppColors.error : AppColors.success,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            _stats(detail),
            const SizedBox(height: AppSpacing.lg),
            if (_isCustomer)
              _salesTable(detail)
            else ...[
              _purchasesTable(detail),
              const SizedBox(height: AppSpacing.lg),
              _dueInvoicesTable(dueInvoices),
            ],
            const SizedBox(height: AppSpacing.lg),
            _paymentsTable(detail),
          ],
        ),
      ),
    );
  }

  Widget _header(PartyDetail detail) {
    return Row(
      children: [
        IconActionButton(
          icon: Icons.arrow_back_rounded,
          tooltip: AppStrings.back,
          onPressed: widget.onBack,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            detail.party.name,
            style: Theme.of(context).textTheme.headlineSmall,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        IconActionButton(
          icon: Icons.edit_outlined,
          tooltip: AppStrings.edit,
          onPressed: () => _edit(detail),
        ),
        IconActionButton(
          icon: Icons.delete_outline_rounded,
          tooltip: _isCustomer
              ? AppStrings.deleteCustomer
              : AppStrings.deleteSupplier,
          color: AppColors.error,
          onPressed: () => _delete(detail),
        ),
      ],
    );
  }

  Widget _info(PartyDetail detail) {
    final party = detail.party;
    final rows = <Widget>[
      _infoRow(AppStrings.phone, party.phone ?? '—'),
      _infoRow(AppStrings.address, party.address ?? '—'),
    ];
    if (party.openingDue > 0) {
      rows.add(
        _infoRow(
          AppStrings.openingDue,
          Money.format(party.openingDue),
          trailing: IconActionButton(
            icon: Icons.edit_outlined,
            tooltip: AppStrings.correctOpeningDue,
            size: 30,
            onPressed: () => _correctOpeningDue(detail),
          ),
        ),
      );
    }
    if (!_isCustomer) {
      if (party.contactName?.isNotEmpty ?? false) {
        rows.add(_infoRow(AppStrings.representativeName, party.contactName!));
      }
      if (party.contactPhone?.isNotEmpty ?? false) {
        rows.add(_infoRow(AppStrings.representativePhone, party.contactPhone!));
      }
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }

  Widget _infoRow(String label, String value, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            flex: 3,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textPrimary),
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  trailing,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actions(PartyDetail detail) {
    return Row(
      children: [
        SizedBox(
          width: 220,
          child: PrimaryButton(
            label: _isCustomer
                ? AppStrings.collectPayment
                : AppStrings.recordPayment,
            onPressed: _processing || detail.party.dueAmount <= 0
                ? null
                : () => _collect(detail),
            leading: const Icon(Icons.payments_outlined, size: 20),
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        SizedBox(
          height: AppSpacing.buttonHeight,
          child: OutlinedButton.icon(
            onPressed: _processing ? null : () => _addOpeningDue(detail),
            icon: const Icon(Icons.note_add_outlined, size: 18),
            label: const Text(AppStrings.addOpeningDue),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, AppSpacing.buttonHeight),
              side: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stats(PartyDetail detail) {
    final dueLabel = _isCustomer
        ? AppStrings.outstandingDue
        : AppStrings.outstandingPayable;
    return Row(
      children: [
        Expanded(
          child: StatCard(
            label: AppStrings.totalPurchases,
            value: Money.format(detail.totalPurchases),
            icon: Icons.receipt_long_outlined,
            caption: AppStrings.allTime,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: StatCard(
            label: AppStrings.totalPaid,
            value: Money.format(detail.totalPaid),
            icon: Icons.payments_outlined,
            caption: AppStrings.allTime,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: StatCard(
            label: dueLabel,
            value: Money.format(detail.party.dueAmount),
            icon: Icons.account_balance_wallet_outlined,
            caption: AppStrings.allTime,
            highlighted: true,
          ),
        ),
      ],
    );
  }

  Widget _salesTable(PartyDetail detail) {
    final items = detail.sales;
    if (items.isEmpty) {
      return _emptySection(AppStrings.salesHistory, AppStrings.noRecentSales);
    }
    return AppDataTable(
      title: AppStrings.salesHistory,
      shrinkWrap: true,
      actionsWidth: 120,
      columns: const [
        AppTableColumn(label: AppStrings.date, flex: 2),
        AppTableColumn(label: AppStrings.invoice, flex: 2),
        AppTableColumn(label: AppStrings.total, flex: 2),
        AppTableColumn(label: AppStrings.paid, flex: 2),
        AppTableColumn(label: AppStrings.due, flex: 2),
      ],
      itemCount: items.length,
      rowBuilder: (index) {
        final item = items[index];
        final sale = item.sale;
        final status = _paymentStatus(sale.totalAmount, sale.paidAmount);
        return AppTableRowData(
          cells: [
            AppFormat.date.format(sale.soldAt),
            sale.invoiceNumber,
            Money.format(sale.totalAmount),
            Money.format(sale.paidAmount),
            Money.format(item.due),
          ],
          status: status.$1,
          statusTone: status.$2,
        );
      },
    );
  }

  Widget _purchasesTable(PartyDetail detail) {
    final items = detail.purchases;
    if (items.isEmpty) {
      return _emptySection(AppStrings.purchaseHistory, AppStrings.noPurchases);
    }
    return AppDataTable(
      title: AppStrings.purchaseHistory,
      shrinkWrap: true,
      actionsWidth: 170,
      columns: const [
        AppTableColumn(label: AppStrings.date, flex: 2),
        AppTableColumn(label: AppStrings.invoice, flex: 2),
        AppTableColumn(label: AppStrings.total, flex: 2),
        AppTableColumn(label: AppStrings.paid, flex: 2),
        AppTableColumn(label: AppStrings.due, flex: 2),
        AppTableColumn(label: AppStrings.paymentDueDate, flex: 2),
      ],
      itemCount: items.length,
      rowBuilder: (index) {
        final item = items[index];
        final purchase = item.purchase;
        final status = _paymentStatus(
          purchase.totalAmount,
          purchase.paidAmount,
        );
        return AppTableRowData(
          cells: [
            AppFormat.date.format(purchase.purchasedAt),
            purchase.invoiceNumber ?? '#${purchase.id}',
            Money.format(purchase.totalAmount),
            Money.format(purchase.paidAmount),
            Money.format(item.due),
            purchase.dueDate == null
                ? '—'
                : AppFormat.date.format(purchase.dueDate!),
          ],
          status: status.$1,
          statusTone: status.$2,
          actions: [
            if (item.due > 0)
              AppTableAction(
                icon: Icons.price_check_rounded,
                tooltip: AppStrings.markPaid,
                onPressed: () => _markPaid(item),
              ),
          ],
        );
      },
    );
  }

  Widget _dueInvoicesTable(List<PartyPurchase> items) {
    if (items.isEmpty) {
      return _emptySection(
        AppStrings.upcomingPayments,
        AppStrings.noDueInvoices,
      );
    }
    return AppDataTable(
      title: AppStrings.upcomingPayments,
      shrinkWrap: true,
      actionsWidth: 170,
      columns: const [
        AppTableColumn(label: AppStrings.invoice, flex: 3),
        AppTableColumn(label: AppStrings.paymentDueDate, flex: 3),
        AppTableColumn(label: AppStrings.due, flex: 2),
      ],
      itemCount: items.length,
      rowBuilder: (index) {
        final item = items[index];
        final purchase = item.purchase;
        final dueDate = purchase.dueDate!;
        final overdue = _isOverdue(dueDate);
        return AppTableRowData(
          cells: [
            purchase.invoiceNumber ?? '#${purchase.id}',
            AppFormat.date.format(dueDate),
            Money.format(item.due),
          ],
          status: overdue ? AppStrings.overdue : AppStrings.upcoming,
          statusTone: overdue ? StatusBadgeTone.error : StatusBadgeTone.info,
          actions: [
            AppTableAction(
              icon: Icons.price_check_rounded,
              tooltip: AppStrings.markPaid,
              onPressed: () => _markPaid(item),
            ),
          ],
        );
      },
    );
  }

  Widget _paymentsTable(PartyDetail detail) {
    final items = detail.payments;
    if (items.isEmpty) {
      return _emptySection(AppStrings.paymentHistory, AppStrings.noPayments);
    }
    return AppDataTable(
      title: AppStrings.paymentHistory,
      shrinkWrap: true,
      actionsWidth: 0,
      columns: const [
        AppTableColumn(label: AppStrings.date, flex: 2),
        AppTableColumn(label: AppStrings.paymentAmount, flex: 2),
        AppTableColumn(label: AppStrings.appliedTo, flex: 2),
        AppTableColumn(label: AppStrings.account, flex: 2),
        AppTableColumn(label: AppStrings.note, flex: 3),
      ],
      itemCount: items.length,
      rowBuilder: (index) {
        final item = items[index];
        return AppTableRowData(
          cells: [
            AppFormat.date.format(item.payment.paidAt),
            Money.format(item.payment.amount),
            item.reference ?? AppStrings.dues,
            item.accountName ?? AppStrings.notRecorded,
            item.payment.note ?? '—',
          ],
        );
      },
    );
  }

  Widget _emptySection(String title, String message) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(height: 80, child: EmptyView(message: message)),
        ],
      ),
    );
  }
}

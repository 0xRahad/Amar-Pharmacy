import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/app_database.dart';
import '../../../data/models/party_models.dart';
import '../../../data/providers.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/app_segmented_toggle.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/empty_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../home/providers/dashboard_provider.dart';
import '../../reports/providers/report_provider.dart';
import '../providers/party_provider.dart';
import '../widgets/party_form_dialog.dart';
import 'party_detail_screen.dart';

class PartiesScreen extends ConsumerStatefulWidget {
  const PartiesScreen({super.key, required this.type});

  final PartyType type;

  @override
  ConsumerState<PartiesScreen> createState() => _PartiesScreenState();
}

class _PartiesScreenState extends ConsumerState<PartiesScreen> {
  static const double _addButtonWidth = 220;
  static const double _actionsWidth = 220;

  final _search = TextEditingController();
  final _scroll = ScrollController();

  Timer? _debounce;
  String _query = '';
  int _filter = 0;
  int? _detailId;

  bool get _isCustomer => widget.type == PartyType.customer;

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

  Future<void> _openForm({Party? existing}) async {
    final names = await ref.read(partyRepositoryProvider).names(widget.type);
    if (!mounted) return;
    final result = await showPartyFormDialog(
      context,
      type: widget.type,
      existingNames: names,
      existing: existing,
    );
    if (result == null || !mounted) return;

    try {
      final repository = ref.read(partyRepositoryProvider);
      if (existing == null) {
        await repository.add(
          widget.type,
          result.name,
          result.phone,
          address: result.address,
          contactName: result.contactName,
          contactPhone: result.contactPhone,
        );
      } else {
        await repository.update(
          existing.id,
          name: result.name,
          phone: result.phone,
          address: result.address,
          contactName: result.contactName,
          contactPhone: result.contactPhone,
        );
        if (!mounted) return;
        ref.invalidate(partyDetailProvider(existing.id));
      }
    } catch (_) {
      if (!mounted) return;
      await showMessageDialog(
        context,
        title: AppStrings.somethingWentWrong,
        message: AppStrings.saveFailed,
      );
    }
  }

  Future<void> _delete(Party party) async {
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
      await ref.read(partyRepositoryProvider).delete(party.id);
      if (!mounted) return;
      ref.invalidate(dashboardProvider);
      ref.invalidate(reportDuesProvider);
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

  AppTableRowData _row(PartySummary summary) {
    final party = summary.party;
    final due = party.dueAmount;
    return AppTableRowData(
      cells: [
        party.name,
        party.phone ?? '—',
        Money.format(summary.totalPurchases),
        Money.format(summary.totalPaid),
        Money.format(due),
      ],
      status: due > 0 ? AppStrings.due : AppStrings.noDue,
      statusTone: due > 0 ? StatusBadgeTone.error : StatusBadgeTone.success,
      actions: [
        AppTableAction(
          icon: Icons.chevron_right_rounded,
          tooltip: AppStrings.view,
          onPressed: () => setState(() => _detailId = party.id),
        ),
        AppTableAction(
          icon: Icons.edit_outlined,
          tooltip: AppStrings.edit,
          onPressed: () => _openForm(existing: party),
        ),
        AppTableAction(
          icon: Icons.delete_outline_rounded,
          tooltip: AppStrings.delete,
          color: AppColors.error,
          onPressed: () => _delete(party),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailId = _detailId;
    if (detailId != null) {
      return PartyDetailScreen(
        partyId: detailId,
        type: widget.type,
        onBack: () => setState(() => _detailId = null),
      );
    }
    return _list(context);
  }

  Widget _list(BuildContext context) {
    final items = ref.watch(
      partyListProvider((
        type: widget.type,
        search: _query,
        duesOnly: _filter == 1,
      )),
    );
    final title = _isCustomer ? AppStrings.customers : AppStrings.suppliers;
    final addLabel = _isCustomer
        ? AppStrings.addCustomer
        : AppStrings.addSupplier;
    final emptyMessage = _query.isNotEmpty || _filter == 1
        ? AppStrings.noData
        : (_isCustomer ? AppStrings.noCustomers : AppStrings.noSuppliers);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(width: AppSpacing.xl),
            Expanded(
              child: AppSearchField(
                controller: _search,
                hintText: AppStrings.searchParties,
                bordered: true,
                onChanged: _onSearch,
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            SizedBox(
              width: _addButtonWidth,
              child: PrimaryButton(
                label: addLabel,
                onPressed: () => _openForm(),
                leading: const Icon(Icons.add_rounded, size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Align(
          alignment: Alignment.centerLeft,
          child: AppSegmentedToggle(
            options: [
              _isCustomer ? AppStrings.allCustomers : AppStrings.allSuppliers,
              AppStrings.withDues,
            ],
            selectedIndex: _filter,
            onChanged: (index) => setState(() => _filter = index),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Expanded(
          child: items.when(
            loading: () => const LoadingView(),
            error: (_, _) =>
                const EmptyView(message: AppStrings.somethingWentWrong),
            data: (list) {
              if (list.isEmpty) {
                return EmptyView(message: emptyMessage);
              }
              return Padding(
                padding: const EdgeInsets.only(
                  right: AppSpacing.sm,
                  bottom: AppSpacing.xl,
                ),
                child: AppDataTable(
                  controller: _scroll,
                  actionsWidth: _actionsWidth,
                  columns: [
                    const AppTableColumn(label: AppStrings.name, flex: 3),
                    const AppTableColumn(label: AppStrings.phone, flex: 2),
                    const AppTableColumn(
                      label: AppStrings.totalPurchases,
                      flex: 2,
                    ),
                    const AppTableColumn(label: AppStrings.totalPaid, flex: 2),
                    AppTableColumn(
                      label: _isCustomer
                          ? AppStrings.outstandingDue
                          : AppStrings.outstandingPayable,
                      flex: 2,
                    ),
                  ],
                  itemCount: list.length,
                  rowBuilder: (index) => _row(list[index]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

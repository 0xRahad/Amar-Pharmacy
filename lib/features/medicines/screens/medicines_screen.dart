import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../data/repositories/settings_repository.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/stock_units.dart';
import '../../../data/local/app_database.dart';
import '../../../data/models/medicine_models.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/medicine_repository.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/empty_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/medicine_provider.dart';
import 'medicine_form_screen.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../core/localization/translator.dart';

class MedicinesScreen extends ConsumerStatefulWidget {
  const MedicinesScreen({super.key});

  @override
  ConsumerState<MedicinesScreen> createState() => _MedicinesScreenState();
}

class _MedicinesScreenState extends ConsumerState<MedicinesScreen> {
  static const double _addButtonWidth = 200;
  static const double _actionsWidth = 220;

  final ScrollController _scroll = ScrollController();
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: ref.read(medicineSearchProvider));
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool _formOpen = false;
  MedicineDetail? _editing;

  void _openForm([MedicineDetail? detail]) {
    setState(() {
      _editing = detail;
      _formOpen = true;
    });
  }

  void _closeForm() => setState(() => _formOpen = false);

  Future<void> _edit(int id) async {
    final detail = await ref.read(medicineDetailProvider(id).future);
    if (detail == null || !mounted) return;
    _openForm(detail);
  }

  Future<void> _delete(Medicine medicine) async {
    final confirmed = await showConfirmDialog(
      context,
      title: AppStrings.deleteMedicine,
      message: '${medicine.name}\n${tr(AppStrings.deleteMedicineMessage)}',
      confirmLabel: AppStrings.delete,
    );
    if (!confirmed) return;
    try {
      await ref.read(medicineRepositoryProvider).delete(medicine.id);
    } on MedicineInUseException {
      if (!mounted) return;
      await showMessageDialog(
        context,
        title: AppStrings.deleteMedicine,
        message: AppStrings.medicineInUse,
      );
    }
  }

  ({String label, StatusBadgeTone tone}) _status(int stock) {
    if (stock <= 0) {
      return (label: AppStrings.outOfStock, tone: StatusBadgeTone.error);
    }
    final threshold =
        ref.watch(settingsProvider).value?.lowStockThreshold ??
        const StoreSettings().lowStockThreshold;
    if (stock <= threshold) {
      return (label: AppStrings.lowStock, tone: StatusBadgeTone.warning);
    }
    return (label: AppStrings.inStock, tone: StatusBadgeTone.success);
  }

  AppTableRowData _row(MedicineSummary summary) {
    final medicine = summary.medicine;
    final status = _status(summary.totalStock);
    final expiry = summary.nearestExpiry;

    return AppTableRowData(
      cells: [
        medicine.name,
        medicine.company ?? '—',
        StockUnits.format(
          unit: medicine.unit,
          quantity: summary.totalStock,
          loose: summary.totalLoose,
          perUnit: medicine.piecesPerUnit,
        ),
        expiry == null ? '—' : AppFormat.date.format(expiry),
      ],
      status: status.label,
      statusTone: status.tone,
      actions: [
        AppTableAction(
          icon: Icons.edit_outlined,
          tooltip: AppStrings.edit,
          onPressed: () => _edit(medicine.id),
        ),
        AppTableAction(
          icon: Icons.delete_outline_rounded,
          tooltip: AppStrings.delete,
          color: AppColors.error,
          onPressed: () => _delete(medicine),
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
          ? MedicineFormScreen(
              key: ValueKey(_editing?.medicine.id ?? 'new'),
              existing: _editing,
              onClose: _closeForm,
            )
          : _list(context),
    );
  }

  Widget _list(BuildContext context) {
    final summaries = ref.watch(medicineSummariesProvider);
    final query = ref.watch(medicineSearchProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              AppStrings.medicines,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(width: AppSpacing.xl),
            Expanded(
              child: AppSearchField(
                controller: _search,
                hintText: AppStrings.searchMedicine,
                bordered: true,
                onChanged: ref.read(medicineSearchProvider.notifier).update,
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            SizedBox(
              width: _addButtonWidth,
              child: PrimaryButton(
                label: AppStrings.addMedicine,
                onPressed: _openForm,
                leading: const Icon(Icons.add_rounded, size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Expanded(
          child: summaries.when(
            loading: () => const LoadingView(),
            error: (_, _) =>
                const EmptyView(message: AppStrings.somethingWentWrong),
            data: (items) {
              if (items.isEmpty) {
                return EmptyView(
                  message: query.trim().isEmpty
                      ? AppStrings.noMedicines
                      : AppStrings.noData,
                );
              }
              return Padding(
                padding: const EdgeInsets.only(
                  right: AppSpacing.sm,
                  bottom: AppSpacing.xl,
                ),
                child: AppDataTable(
                  controller: _scroll,
                  actionsWidth: _actionsWidth,
                  columns: const [
                    AppTableColumn(label: AppStrings.name, flex: 3),
                    AppTableColumn(label: AppStrings.company, flex: 2),
                    AppTableColumn(label: AppStrings.stock, flex: 2),
                    AppTableColumn(label: AppStrings.nearestExpiry, flex: 2),
                  ],
                  itemCount: items.length,
                  rowBuilder: (index) => _row(items[index]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

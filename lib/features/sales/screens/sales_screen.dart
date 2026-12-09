import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/constants/medicine_options.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/stock_units.dart';
import '../../../data/local/app_database.dart';
import '../../../data/models/sale_models.dart';
import '../../../data/providers.dart';
import '../../../shared/widgets/add_party_dialog.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/app_segmented_toggle.dart';
import '../../../shared/widgets/empty_view.dart';
import '../../../shared/widgets/icon_action_button.dart';
import '../../../shared/widgets/quantity_stepper.dart';
import '../../../shared/widgets/loading_view.dart';
import '../providers/sale_provider.dart';
import '../widgets/billing_panel.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../core/localization/translator.dart';

class _CartLine {
  _CartLine(this.item);

  final Key key = UniqueKey();
  final SellableMedicine item;
  int quantity = 1;
  bool loose = false;

  int get unitPrice =>
      loose ? (item.salePrice / item.perUnit!).round() : item.salePrice;

  int get total => unitPrice * quantity;

  int get available => item.available(asPieces: loose);
}

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  static const double _billingWidth = 420;

  final _search = TextEditingController();
  final _discount = TextEditingController();
  final _paid = TextEditingController();
  final List<_CartLine> _cart = [];

  String _query = '';
  Party? _customer;
  bool _saving = false;
  String? _error;
  String? _success;

  @override
  void initState() {
    super.initState();
    _discount.addListener(_refresh);
    _paid.addListener(_refresh);
  }

  @override
  void dispose() {
    _search.dispose();
    _discount.dispose();
    _paid.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  int get _subtotal => _cart.fold(0, (sum, line) => sum + line.total);

  int get _discountValue => Money.parse(_discount.text) ?? 0;

  int get _total => (_subtotal - _discountValue).clamp(0, _subtotal);

  int get _paidValue =>
      Money.parse(_paid.text) ?? (_customer == null ? _total : 0);

  int get _due => (_total - _paidValue).clamp(0, _total);

  int _inCart(int medicineId) => _cart
      .where((l) => l.item.medicine.id == medicineId)
      .fold(0, (sum, l) => sum + l.quantity);

  void _add(SellableMedicine item) {
    final existing = _cart
        .where((l) => l.item.medicine.id == item.medicine.id && !l.loose)
        .firstOrNull;
    setState(() {
      _error = null;
      _success = null;
      if (existing == null) {
        _cart.add(_CartLine(item));
      } else if (existing.quantity < existing.available) {
        existing.quantity++;
      } else {
        _error = tr(AppStrings.maxStock)
            .replaceFirst('%s', '${existing.available}');
      }
    });
  }

  void _remove(_CartLine line) => setState(() => _cart.remove(line));

  Future<void> _addCustomer(List<Party> customers) async {
    final result = await showAddPartyDialog(
      context,
      title: AppStrings.addCustomer,
      existingNames: customers.map((c) => c.name.toLowerCase()).toSet(),
    );
    if (result == null) return;
    final party = await ref
        .read(partyRepositoryProvider)
        .add(PartyType.customer, result.name, result.phone);
    if (mounted) setState(() => _customer = party);
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_cart.isEmpty) {
      setState(() {
        _success = null;
        _error = AppStrings.cartEmpty;
      });
      return;
    }
    if (_discountValue > _subtotal) {
      setState(() => _error = AppStrings.discountTooHigh);
      return;
    }
    if (_paidValue > _total) {
      setState(() => _error = AppStrings.paidTooHigh);
      return;
    }
    if (_customer == null && _due > 0) {
      setState(() => _error = AppStrings.walkInFull);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
      _success = null;
    });

    try {
      await ref
          .read(saleRepositoryProvider)
          .save(
            SaleInput(
              partyId: _customer?.id,
              soldAt: DateTime.now(),
              discount: _discountValue,
              paid: Money.parse(_paid.text),
              items: [
                for (final line in _cart)
                  SaleItemInput(
                    medicineId: line.item.medicine.id,
                    quantity: line.quantity,
                    unitPrice: line.unitPrice,
                    loose: line.loose,
                  ),
              ],
            ),
          );
      ref.invalidate(sellableProvider);
      if (!mounted) return;
      _reset();
      setState(() => _success = AppStrings.saleComplete);
    } on InsufficientStockException catch (e) {
      ref.invalidate(sellableProvider);
      if (mounted) {
        setState(() {
          _saving = false;
          _error = tr(AppStrings.notEnoughStock)
              .replaceFirst('%s', e.medicineName);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = AppStrings.saveFailed;
        });
      }
    }
  }

  void _reset() {
    setState(() {
      _cart.clear();
      _customer = null;
      _saving = false;
      _error = null;
      _success = null;
      _discount.clear();
      _paid.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customersProvider).value ?? const <Party>[];

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _catalogPanel(context)),
          const SizedBox(width: AppSpacing.lg),
          SizedBox(
            width: _billingWidth,
            child: BillingPanel(
              cart: _cartList(context),
              hasItems: _cart.isNotEmpty,
              onClear: _reset,
              customers: customers,
              customer: _customer,
              onCustomerChanged: (party) => setState(() => _customer = party),
              onAddCustomer: () => _addCustomer(customers),
              subtotal: _subtotal,
              discount: _discount,
              total: _total,
              paid: _paid,
              due: _due,
              error: _error,
              success: _success,
              saving: _saving,
              onSave: _save,
            ),
          ),
        ],
      ),
    );
  }

  Widget _catalogPanel(BuildContext context) {
    final results = ref.watch(sellableProvider(_query));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSearchField(
            controller: _search,
            hintText: AppStrings.searchMedicine,
            bordered: true,
            onChanged: (value) => setState(() => _query = value.trim()),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: results.when(
              loading: () => const LoadingView(),
              error: (_, _) =>
                  const EmptyView(message: AppStrings.somethingWentWrong),
              data: (items) => items.isEmpty
                  ? const EmptyView(message: AppStrings.noStockResults)
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (_, index) => _resultTile(items[index]),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultTile(SellableMedicine item) {
    final medicine = item.medicine;
    final textTheme = Theme.of(context).textTheme;
    final count = _inCart(medicine.id);
    final subtitle = [
      if (medicine.genericName?.isNotEmpty ?? false) medicine.genericName!,
      '${tr(AppStrings.stock)}: ${StockUnits.format(unit: medicine.unit, quantity: item.quantity, loose: item.loose, perUnit: medicine.piecesPerUnit)}',
    ].join('  ·  ');

    return Material(
      color: count > 0 ? AppColors.accentSoft : AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        hoverColor: AppColors.accentSoft,
        onTap: () => _add(item),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medicine.name,
                      style: textTheme.titleSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(Money.format(item.salePrice), style: textTheme.titleSmall),
              const SizedBox(width: AppSpacing.md),
              count > 0
                  ? CircleAvatar(
                      radius: 14,
                      backgroundColor: AppColors.lime,
                      child: Text(
                        '$count',
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.forest,
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.add_circle_outline_rounded,
                      size: 28,
                      color: AppColors.pine,
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cartList(BuildContext context) {
    if (_cart.isEmpty) {
      return const EmptyView(message: AppStrings.cartEmpty);
    }
    return ListView.separated(
      itemCount: _cart.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, index) => _cartTile(_cart[index]),
    );
  }

  Widget _cartTile(_CartLine line) {
    final textTheme = Theme.of(context).textTheme;
    final medicine = line.item.medicine;

    return Container(
      key: line.key,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  medicine.name,
                  style: textTheme.titleSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(Money.format(line.total), style: textTheme.titleSmall),
              const SizedBox(width: AppSpacing.xs),
              IconActionButton(
                icon: Icons.close_rounded,
                tooltip: AppStrings.delete,
                color: AppColors.error,
                size: 32,
                onPressed: () => _remove(line),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              if (line.item.canSellLoose)
                AppSegmentedToggle(
                  options: const [MedicineOptions.strip, AppStrings.pieces],
                  selectedIndex: line.loose ? 1 : 0,
                  onChanged: (index) => setState(() {
                    line.loose = index == 1;
                    line.quantity = 1;
                  }),
                )
              else
                Text(
                  '${Money.format(line.unitPrice)} / ${tr(medicine.unit)}',
                  style: textTheme.bodySmall,
                ),
              const Spacer(),
              QuantityStepper(
                value: line.quantity,
                max: line.available,
                onChanged: (value) => setState(() => line.quantity = value),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/services.dart';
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
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/empty_view.dart';
import '../../../shared/widgets/icon_action_button.dart';
import '../../../shared/widgets/loading_view.dart';
import '../providers/sale_provider.dart';
import '../widgets/billing_panel.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../core/localization/translator.dart';

class _CartLine {
  _CartLine(this.item, VoidCallback onChanged)
    : quantity = TextEditingController(text: '1') {
    quantity.addListener(onChanged);
  }

  final Key key = UniqueKey();
  final SellableMedicine item;
  final TextEditingController quantity;
  bool loose = false;

  int get unitPrice =>
      loose ? (item.salePrice / item.perUnit!).round() : item.salePrice;

  int get amount => int.tryParse(quantity.text.trim()) ?? 0;

  int get total => unitPrice * amount;

  int get available => item.available(asPieces: loose);

  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback((_) => quantity.dispose());
  }
}

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  static const double _billingWidth = 340;

  final _formKey = GlobalKey<FormState>();
  final _search = TextEditingController();
  final _discount = TextEditingController();
  final _paid = TextEditingController();
  final List<_CartLine> _cart = [];

  String _query = '';
  Party? _customer;
  bool _saving = false;
  String? _error;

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
    for (final line in _cart) {
      line.dispose();
    }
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

  void _add(SellableMedicine item) {
    final existing = _cart
        .where((l) => l.item.medicine.id == item.medicine.id && !l.loose)
        .firstOrNull;
    setState(() {
      _error = null;
      if (existing == null) {
        _cart.add(_CartLine(item, _refresh));
      } else {
        existing.quantity.text = '${existing.amount + 1}';
      }
    });
  }

  void _remove(_CartLine line) {
    setState(() => _cart.remove(line));
    line.dispose();
  }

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

  String? _quantityError(_CartLine line, String? value) {
    final number = int.tryParse(value?.trim() ?? '');
    if (number == null || number <= 0) return AppStrings.invalidNumber;
    if (number > line.available) {
      return tr(AppStrings.maxStock).replaceFirst('%s', '${line.available}');
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_cart.isEmpty) {
      setState(() => _error = AppStrings.cartEmpty);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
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
                    quantity: line.amount,
                    unitPrice: line.unitPrice,
                    loose: line.loose,
                  ),
              ],
            ),
          );
      ref.invalidate(sellableProvider);
      if (!mounted) return;
      _reset();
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
    for (final line in _cart) {
      line.dispose();
    }
    setState(() {
      _cart.clear();
      _customer = null;
      _saving = false;
      _error = null;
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
              saving: _saving,
              onSave: _save,
            ),
          ),
        ],
      ),
    );
  }

  Widget _catalogPanel(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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
            flex: 2,
            child: results.when(
              loading: () => const LoadingView(),
              error: (_, _) =>
                  const EmptyView(message: AppStrings.somethingWentWrong),
              data: (items) => items.isEmpty
                  ? const EmptyView(message: AppStrings.noStockResults)
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, index) => _resultTile(items[index]),
                    ),
            ),
          ),
          const Divider(height: AppSpacing.xl),
          Text(AppStrings.cart, style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            flex: 3,
            child: _cart.isEmpty
                ? const EmptyView(message: AppStrings.cartEmpty)
                : Form(
                    key: _formKey,
                    child: ListView.separated(
                      itemCount: _cart.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (_, index) => _cartTile(_cart[index]),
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

    return InkWell(
      mouseCursor: SystemMouseCursors.click,
      hoverColor: AppColors.accentSoft,
      onTap: () => _add(item),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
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
                  Text(
                    '${tr(AppStrings.stock)}: ${StockUnits.format(unit: medicine.unit, quantity: item.quantity, loose: item.loose, perUnit: medicine.piecesPerUnit)}',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Text(Money.edit(item.salePrice), style: textTheme.titleSmall),
            const SizedBox(width: AppSpacing.sm),
            const Icon(
              Icons.add_circle_outline_rounded,
              size: 20,
              color: AppColors.pine,
            ),
          ],
        ),
      ),
    );
  }

  Widget _cartTile(_CartLine line) {
    final textTheme = Theme.of(context).textTheme;
    final medicine = line.item.medicine;

    return Row(
      key: line.key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  medicine.name,
                  style: textTheme.titleSmall,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (line.item.canSellLoose)
                  AppSegmentedToggle(
                    options: const [MedicineOptions.strip, AppStrings.pieces],
                    selectedIndex: line.loose ? 1 : 0,
                    onChanged: (index) => setState(() {
                      line.loose = index == 1;
                      line.quantity.text = '1';
                    }),
                  )
                else
                  Text(medicine.unit, style: textTheme.bodySmall),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        SizedBox(
          width: 100,
          child: AppTextField(
            controller: line.quantity,
            label: AppStrings.quantity,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (value) => _quantityError(line, value),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        SizedBox(
          width: 90,
          height: 48,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(Money.edit(line.total), style: textTheme.titleSmall),
              Text(
                '@ ${Money.edit(line.unitPrice)}',
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        IconActionButton(
          icon: Icons.delete_outline_rounded,
          tooltip: AppStrings.delete,
          color: AppColors.error,
          size: 48,
          onPressed: () => _remove(line),
        ),
      ],
    );
  }
}

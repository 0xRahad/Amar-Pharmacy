import 'dart:async';

import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/constants/medicine_options.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/stock_units.dart';
import '../../../data/local/app_database.dart';
import '../../../data/models/account_models.dart';
import '../../../data/models/sale_models.dart';
import '../../../data/providers.dart';
import '../../home/providers/dashboard_provider.dart';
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
  static const double _minBillingWidth = 360;
  static const double _maxBillingWidth = 480;

  final _search = TextEditingController();
  final _discount = TextEditingController();
  final _paid = TextEditingController();
  final List<_CartLine> _cart = [];

  Timer? _debounce;
  String _query = '';
  int _filter = 0;
  Party? _customer;
  int? _accountId;
  bool _saving = false;
  String? _error;
  String? _success;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _discount.dispose();
    _paid.dispose();
    super.dispose();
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
              accountId: _accountId,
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
      ref.invalidate(dashboardProvider);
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
      _accountId = null;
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
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final accountId = _accountId ?? defaultAccountId(accounts);
    final cart = _cartList(context);
    final summary = tr(AppStrings.cartSummary)
        .replaceFirst('%s', '${_cart.length}')
        .replaceFirst(
          '%s',
          '${_cart.fold<int>(0, (sum, l) => sum + l.quantity)}',
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final billingWidth = (constraints.maxWidth * 0.46)
            .clamp(_minBillingWidth, _maxBillingWidth)
            .toDouble();

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _catalogPanel(context)),
              const SizedBox(width: AppSpacing.lg),
              SizedBox(
                width: billingWidth,
                child: ListenableBuilder(
                  listenable: Listenable.merge([_discount, _paid]),
                  builder: (context, _) => BillingPanel(
                    cart: cart,
                    summary: summary,
                    hasItems: _cart.isNotEmpty,
                    onClear: _reset,
                    customers: customers,
                    customer: _customer,
                    onCustomerChanged: (party) =>
                        setState(() => _customer = party),
                    onAddCustomer: () => _addCustomer(customers),
                    subtotal: _subtotal,
                    discount: _discount,
                    total: _total,
                    paid: _paid,
                    due: _due,
                    accounts: accounts,
                    accountId: accountId,
                    onAccountChanged: (id) => setState(() => _accountId = id),
                    showAccountSelector: _paidValue > 0,
                    error: _error,
                    success: _success,
                    saving: _saving,
                    onSave: _save,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<SellableMedicine> _filtered(
    List<SellableMedicine> items,
    StoreSettings settings,
  ) {
    final limit = DateTime.now().add(
      Duration(days: settings.expiryWarningDays),
    );
    return switch (_filter) {
      1 =>
        items.where((i) => i.quantity <= settings.lowStockThreshold).toList(),
      2 =>
        items
            .where((i) => i.expiry != null && i.expiry!.isBefore(limit))
            .toList(),
      _ => items,
    };
  }

  Widget _catalogPanel(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(settingsProvider).value ?? const StoreSettings();
    final results = ref.watch(sellableProvider(_query));
    final cartQty = <int, int>{};
    for (final line in _cart) {
      final id = line.item.medicine.id;
      cartQty[id] = (cartQty[id] ?? 0) + line.quantity;
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.medicineInventory, style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          AppSearchField(
            controller: _search,
            hintText: AppStrings.searchMedicine,
            bordered: true,
            onChanged: (value) {
              _debounce?.cancel();
              _debounce = Timer(
                const Duration(milliseconds: 250),
                () => setState(() => _query = value.trim()),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: AppSegmentedToggle(
              options: const [
                AppStrings.filterAll,
                AppStrings.lowStock,
                AppStrings.expiringSoon,
              ],
              selectedIndex: _filter,
              onChanged: (index) => setState(() => _filter = index),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _headerRow(const [
            (AppStrings.medicine, 5),
            (AppStrings.stock, 3),
            (AppStrings.expiry, 2),
            (AppStrings.colPrice, 2),
          ], trailing: 44),
          Expanded(
            child: results.when(
              loading: () => const LoadingView(),
              error: (_, _) =>
                  const EmptyView(message: AppStrings.somethingWentWrong),
              data: (all) {
                final items = _filtered(all, settings);
                if (items.isEmpty) {
                  return const EmptyView(message: AppStrings.noStockResults);
                }
                return Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, index) => _resultRow(
                          items[index],
                          cartQty,
                          settings.lowStockThreshold,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          tr(AppStrings.showingCount)
                              .replaceFirst('%s', '${items.length}'),
                          style: textTheme.bodySmall,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerRow(List<(String, int)> columns, {double trailing = 0}) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        children: [
          for (final column in columns)
            Expanded(
              flex: column.$2,
              child: Text(
                column.$1,
                style: AppTypography.tableHeader,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          SizedBox(width: trailing),
        ],
      ),
    );
  }

  Widget _resultRow(
    SellableMedicine item,
    Map<int, int> cartQty,
    int lowStockThreshold,
  ) {
    final medicine = item.medicine;
    final textTheme = Theme.of(context).textTheme;
    final count = cartQty[medicine.id] ?? 0;
    final low = item.quantity <= lowStockThreshold;
    final subtitle = [
      if (medicine.genericName?.isNotEmpty ?? false) medicine.genericName!,
      if (medicine.category?.isNotEmpty ?? false) tr(medicine.category!),
    ].join(' · ');

    final radius = BorderRadius.circular(AppSpacing.radiusSm);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: count > 0 ? AppColors.accentSoft : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          mouseCursor: count > 0
              ? SystemMouseCursors.basic
              : SystemMouseCursors.click,
          hoverColor: AppColors.accentSoft,
          borderRadius: radius,
          onTap: count > 0 ? null : () => _add(item),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medicine.name,
                        style: textTheme.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          style: textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    StockUnits.format(
                      unit: medicine.unit,
                      quantity: item.quantity,
                      loose: item.loose,
                      perUnit: medicine.piecesPerUnit,
                    ),
                    style: textTheme.titleSmall?.copyWith(
                      color: low ? AppColors.warning : AppColors.pine,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    item.expiry == null
                        ? '-'
                        : DateFormat('MM/yy').format(item.expiry!),
                    style: AppTypography.tableCell,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    Money.format(item.salePrice),
                    style: AppTypography.tableCell,
                  ),
                ),
                SizedBox(
                  width: 44,
                  child: count > 0
                      ? CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.lime,
                          child: Text(
                            '$count',
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.forest,
                            ),
                          ),
                        )
                      : Container(
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.accentSoft,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusSm,
                            ),
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            size: 20,
                            color: AppColors.pine,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cartList(BuildContext context) {
    if (_cart.isEmpty) {
      return const EmptyView(message: AppStrings.cartEmpty);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _headerRow(const [
          (AppStrings.colItem, 4),
          (AppStrings.colQty, 4),
          (AppStrings.total, 2),
        ], trailing: 32),
        Expanded(
          child: ListView.separated(
            itemCount: _cart.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, index) => _cartRow(_cart[index]),
          ),
        ),
      ],
    );
  }

  Widget _cartRow(_CartLine line) {
    final textTheme = Theme.of(context).textTheme;
    final medicine = line.item.medicine;

    return Padding(
      key: line.key,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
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
                      line.quantity = 1;
                    }),
                  )
                else
                  Text(
                    '${Money.format(line.unitPrice)} / ${tr(medicine.unit)}',
                    style: textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Align(
              alignment: Alignment.centerLeft,
              child: QuantityStepper(
                value: line.quantity,
                max: line.available,
                onChanged: (value) => setState(() => line.quantity = value),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(Money.format(line.total), style: textTheme.titleSmall),
          ),
          IconActionButton(
            icon: Icons.close_rounded,
            tooltip: AppStrings.delete,
            color: AppColors.error,
            size: 32,
            onPressed: () => _remove(line),
          ),
        ],
      ),
    );
  }
}

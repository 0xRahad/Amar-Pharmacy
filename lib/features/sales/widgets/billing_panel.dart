import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/app_database.dart';
import '../../../shared/widgets/account_dropdown.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_dropdown_field.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/icon_action_button.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/app_text.dart';

class BillingPanel extends StatelessWidget {
  const BillingPanel({
    super.key,
    required this.cart,
    required this.summary,
    required this.hasItems,
    required this.onClear,
    required this.customers,
    required this.customer,
    required this.onCustomerChanged,
    required this.onAddCustomer,
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.paid,
    required this.due,
    required this.accounts,
    required this.accountId,
    required this.onAccountChanged,
    required this.showAccountSelector,
    required this.onSave,
    this.error,
    this.success,
    this.saving = false,
  });

  final Widget cart;
  final String summary;
  final bool hasItems;
  final VoidCallback onClear;
  final List<Party> customers;
  final Party? customer;
  final ValueChanged<Party?> onCustomerChanged;
  final VoidCallback onAddCustomer;
  final int subtotal;
  final TextEditingController discount;
  final int total;
  final TextEditingController paid;
  final int due;
  final List<Account> accounts;
  final int? accountId;
  final ValueChanged<int?> onAccountChanged;
  final bool showAccountSelector;
  final VoidCallback onSave;
  final String? error;
  final String? success;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    const money = TextInputType.numberWithOptions(decimal: true);
    final names = [AppStrings.walkIn, ...customers.map((c) => c.name)];
    final message = error ?? success;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.currentInvoice,
                  style: textTheme.titleMedium,
                ),
              ),
              if (hasItems)
                TextButton(
                  onPressed: saving ? null : onClear,
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  child: const Text(AppStrings.clearAll),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppDropdownField(
                  key: ValueKey(customer?.id),
                  label: AppStrings.customer,
                  items: names,
                  value: customer?.name ?? AppStrings.walkIn,
                  onChanged: (name) => onCustomerChanged(
                    customers.where((c) => c.name == name).firstOrNull,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconActionButton(
                icon: Icons.person_add_alt_1_outlined,
                tooltip: AppStrings.addCustomer,
                size: 48,
                onPressed: onAddCustomer,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(child: cart),
          if (hasItems)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(summary, style: textTheme.bodySmall),
            ),
          const Divider(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: discount,
                  label: AppStrings.discount,
                  keyboardType: money,
                  inputFormatters: decimal,
                  enabled: !saving,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppTextField(
                  controller: paid,
                  label: AppStrings.paidAmount,
                  keyboardType: money,
                  inputFormatters: decimal,
                  enabled: !saving,
                ),
              ),
            ],
          ),
          if (showAccountSelector) ...[
            const SizedBox(height: AppSpacing.md),
            AccountDropdown(
              accounts: accounts,
              value: accountId,
              onChanged: onAccountChanged,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          _line(textTheme, AppStrings.subtotal, Money.format(subtotal)),
          const SizedBox(height: AppSpacing.xs),
          _line(
            textTheme,
            AppStrings.dueAmount,
            Money.format(due),
            color: due > 0 ? AppColors.error : null,
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.grandTotal,
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.pine,
                    ),
                  ),
                ),
                Text(
                  Money.format(total),
                  style: textTheme.headlineSmall?.copyWith(
                    color: AppColors.pine,
                  ),
                ),
              ],
            ),
          ),
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                message,
                style: textTheme.bodySmall?.copyWith(
                  color: error != null ? AppColors.error : AppColors.success,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: AppStrings.completeSale,
            isLoading: saving,
            onPressed: onSave,
            leading: const Icon(Icons.check_rounded, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _line(
    TextTheme textTheme,
    String label,
    String value, {
    bool strong = false,
    Color? color,
  }) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: strong ? textTheme.titleSmall : textTheme.bodyMedium,
        ),
      ),
      Text(
        value,
        style: (strong ? textTheme.titleLarge : textTheme.bodyMedium)?.copyWith(
          color: color,
        ),
      ),
    ],
  );
}

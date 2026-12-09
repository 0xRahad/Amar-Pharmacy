import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/app_database.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_dropdown_field.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/icon_action_button.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/app_text.dart';

class BillingPanel extends StatelessWidget {
  const BillingPanel({
    super.key,
    required this.customers,
    required this.customer,
    required this.onCustomerChanged,
    required this.onAddCustomer,
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.paid,
    required this.due,
    required this.onSave,
    this.error,
    this.saving = false,
  });

  final List<Party> customers;
  final Party? customer;
  final ValueChanged<Party?> onCustomerChanged;
  final VoidCallback onAddCustomer;
  final int subtotal;
  final TextEditingController discount;
  final int total;
  final TextEditingController paid;
  final int due;
  final VoidCallback onSave;
  final String? error;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    const money = TextInputType.numberWithOptions(decimal: true);
    final names = [AppStrings.walkIn, ...customers.map((c) => c.name)];

    Widget line(String label, String value, {bool strong = false}) => Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: strong ? textTheme.titleSmall : textTheme.bodyMedium,
          ),
        ),
        Text(
          value,
          style: strong ? textTheme.titleMedium : textTheme.bodyMedium,
        ),
      ],
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.billing, style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.lg),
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
          const SizedBox(height: AppSpacing.xl),
          line(AppStrings.subtotal, Money.edit(subtotal)),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: discount,
            label: AppStrings.discount,
            keyboardType: money,
            inputFormatters: decimal,
            enabled: !saving,
          ),
          const SizedBox(height: AppSpacing.lg),
          line(AppStrings.grandTotal, Money.edit(total), strong: true),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: paid,
            label: AppStrings.paidAmount,
            keyboardType: money,
            inputFormatters: decimal,
            enabled: !saving,
          ),
          const SizedBox(height: AppSpacing.md),
          line(AppStrings.dueAmount, Money.edit(due), strong: true),
          const Spacer(),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text(
                error!,
                style: textTheme.bodySmall?.copyWith(color: AppColors.error),
              ),
            ),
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
}

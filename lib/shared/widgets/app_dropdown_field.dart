import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'app_text.dart';
import '../../core/localization/translator.dart';

class AppDropdownField extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.items,
    required this.onChanged,
    this.value,
    this.icon,
  });

  final String label;
  final List<String> items;
  final String? value;
  final ValueChanged<String?> onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      side: const BorderSide(color: AppColors.border),
    );

    return DropdownMenu<String>(
      expandedInsets: EdgeInsets.zero,
      initialSelection: value,
      label: Text(label),
      requestFocusOnTap: false,
      onSelected: onChanged,
      leadingIcon: icon == null
          ? null
          : Icon(icon, size: 20, color: AppColors.textSecondary),
      trailingIcon: const Icon(
        Icons.keyboard_arrow_down_rounded,
        color: AppColors.textSecondary,
      ),
      selectedTrailingIcon: const Icon(
        Icons.keyboard_arrow_up_rounded,
        color: AppColors.textSecondary,
      ),
      textStyle: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: AppColors.textPrimary),
      menuStyle: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(AppColors.background),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shadowColor: const WidgetStatePropertyAll(AppColors.border),
        elevation: const WidgetStatePropertyAll(2),
        shape: WidgetStatePropertyAll(shape),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(vertical: AppSpacing.xs),
        ),
      ),
      dropdownMenuEntries: [
        for (final item in items)
          DropdownMenuEntry<String>(
            value: item,
            label: tr(item),
            style: ButtonStyle(
              mouseCursor: const WidgetStatePropertyAll(
                SystemMouseCursors.click,
              ),
              foregroundColor: const WidgetStatePropertyAll(
                AppColors.textPrimary,
              ),
              overlayColor: WidgetStatePropertyAll(
                AppColors.accentSoft.withValues(alpha: 0.6),
              ),
            ),
          ),
      ],
    );
  }
}

import 'dart:async';

import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'app_text_field.dart';
import 'app_text.dart';

class AppAutocompleteField<T extends Object> extends StatelessWidget {
  const AppAutocompleteField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.optionsBuilder,
    required this.labelOf,
    required this.onSelected,
    this.onChanged,
    this.validator,
    this.enabled = true,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final FutureOr<Iterable<T>> Function(String query) optionsBuilder;
  final String Function(T option) labelOf;
  final ValueChanged<T> onSelected;
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => RawAutocomplete<T>(
        textEditingController: controller,
        focusNode: focusNode,
        displayStringForOption: labelOf,
        optionsBuilder: (value) => optionsBuilder(value.text),
        onSelected: onSelected,
        fieldViewBuilder: (context, controller, focusNode, _) => AppTextField(
          controller: controller,
          focusNode: focusNode,
          label: label,
          icon: Icons.search_rounded,
          validator: validator,
          onChanged: onChanged,
          enabled: enabled,
        ),
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Material(
              color: AppColors.background,
              elevation: 2,
              shadowColor: AppColors.border,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                side: const BorderSide(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                width: constraints.maxWidth,
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  shrinkWrap: true,
                  children: [
                    for (final option in options)
                      InkWell(
                        mouseCursor: SystemMouseCursors.click,
                        hoverColor: AppColors.accentSoft,
                        onTap: () => onSelected(option),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.md,
                          ),
                          child: Text(
                            labelOf(option),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.textPrimary),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

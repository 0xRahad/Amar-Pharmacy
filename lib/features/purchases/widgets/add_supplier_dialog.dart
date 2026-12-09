import 'package:material_ui/material_ui.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_text_field.dart';

Future<({String name, String? phone})?> showAddSupplierDialog(
  BuildContext context, {
  required Set<String> existingNames,
}) {
  return showDialog<({String name, String? phone})>(
    context: context,
    builder: (context) => _AddSupplierDialog(existingNames: existingNames),
  );
}

class _AddSupplierDialog extends StatefulWidget {
  const _AddSupplierDialog({required this.existingNames});

  final Set<String> existingNames;

  @override
  State<_AddSupplierDialog> createState() => _AddSupplierDialogState();
}

class _AddSupplierDialogState extends State<_AddSupplierDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim().toLowerCase() ?? '';
    if (name.isEmpty) return AppStrings.fieldRequired;
    if (widget.existingNames.contains(name) ||
        name == AppStrings.walkIn.toLowerCase()) {
      return AppStrings.supplierExists;
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final phone = _phone.text.trim();
    Navigator.of(context)
        .pop((name: _name.text.trim(), phone: phone.isEmpty ? null : phone));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.addSupplier),
      content: SizedBox(
        width: 360,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: _name,
                label: AppStrings.name,
                validator: _validateName,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                controller: _phone,
                label: AppStrings.phone,
                keyboardType: TextInputType.phone,
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          child: const Text(AppStrings.cancel),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text(AppStrings.addSupplier),
        ),
      ],
    );
  }
}

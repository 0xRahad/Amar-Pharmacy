import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/strings/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'app_text_field.dart';
import 'app_text.dart';

Future<({String name, String? phone})?> showAddPartyDialog(
  BuildContext context, {
  required String title,
  required Set<String> existingNames,
}) {
  return showDialog<({String name, String? phone})>(
    context: context,
    builder: (context) =>
        _AddPartyDialog(title: title, existingNames: existingNames),
  );
}

class _AddPartyDialog extends StatefulWidget {
  const _AddPartyDialog({required this.title, required this.existingNames});

  final String title;
  final Set<String> existingNames;

  @override
  State<_AddPartyDialog> createState() => _AddPartyDialogState();
}

class _AddPartyDialogState extends State<_AddPartyDialog> {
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
      return AppStrings.nameExists;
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
      title: Text(widget.title),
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
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            minimumSize: const Size(0, AppSpacing.buttonHeight),
          ),
          child: const Text(AppStrings.cancel),
        ),
        ElevatedButton(onPressed: _submit, child: const Text(AppStrings.add)),
      ],
    );
  }
}

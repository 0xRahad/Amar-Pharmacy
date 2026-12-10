import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/local/app_database.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../shared/widgets/app_text_field.dart';

class PartyFormResult {
  const PartyFormResult({
    required this.name,
    this.phone,
    this.address,
    this.contactName,
    this.contactPhone,
  });

  final String name;
  final String? phone;
  final String? address;
  final String? contactName;
  final String? contactPhone;
}

Future<PartyFormResult?> showPartyFormDialog(
  BuildContext context, {
  required PartyType type,
  required Set<String> existingNames,
  Party? existing,
}) {
  return showDialog<PartyFormResult>(
    context: context,
    builder: (_) => _PartyFormDialog(
      type: type,
      existingNames: existingNames,
      existing: existing,
    ),
  );
}

class _PartyFormDialog extends StatefulWidget {
  const _PartyFormDialog({
    required this.type,
    required this.existingNames,
    this.existing,
  });

  final PartyType type;
  final Set<String> existingNames;
  final Party? existing;

  @override
  State<_PartyFormDialog> createState() => _PartyFormDialogState();
}

class _PartyFormDialogState extends State<_PartyFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _contactName;
  late final TextEditingController _contactPhone;

  bool get _isSupplier => widget.type == PartyType.supplier;

  @override
  void initState() {
    super.initState();
    final party = widget.existing;
    _name = TextEditingController(text: party?.name ?? '');
    _phone = TextEditingController(text: party?.phone ?? '');
    _address = TextEditingController(text: party?.address ?? '');
    _contactName = TextEditingController(text: party?.contactName ?? '');
    _contactPhone = TextEditingController(text: party?.contactPhone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _contactName.dispose();
    _contactPhone.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim().toLowerCase() ?? '';
    if (name.isEmpty) return AppStrings.fieldRequired;
    if (name == AppStrings.walkIn.toLowerCase()) return AppStrings.nameExists;
    final original = widget.existing?.name.toLowerCase();
    if (name != original && widget.existingNames.contains(name)) {
      return AppStrings.nameExists;
    }
    return null;
  }

  String? _optional(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      PartyFormResult(
        name: _name.text.trim(),
        phone: _optional(_phone),
        address: _optional(_address),
        contactName: _isSupplier ? _optional(_contactName) : null,
        contactPhone: _isSupplier ? _optional(_contactPhone) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final title = isEdit
        ? (_isSupplier ? AppStrings.editSupplier : AppStrings.editCustomer)
        : (_isSupplier ? AppStrings.addSupplier : AppStrings.addCustomer);

    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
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
                  label: AppStrings.phoneOptional,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  controller: _address,
                  label: AppStrings.addressOptional,
                  textInputAction: TextInputAction.next,
                ),
                if (_isSupplier) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    controller: _contactName,
                    label: AppStrings.representativeNameOptional,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    controller: _contactPhone,
                    label: AppStrings.representativePhoneOptional,
                    keyboardType: TextInputType.phone,
                    onSubmitted: (_) => _submit(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        ElevatedButton(onPressed: _submit, child: const Text(AppStrings.save)),
      ],
    );
  }
}

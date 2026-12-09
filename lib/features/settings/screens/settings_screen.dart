import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../auth/providers/auth_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const double _maxWidth = 640;
  static const double _buttonWidth = 160;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _lowStock;
  late final TextEditingController _expiryDays;

  bool _saving = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    const defaults = StoreSettings();
    _lowStock = TextEditingController(text: '${defaults.lowStockThreshold}');
    _expiryDays = TextEditingController(text: '${defaults.expiryWarningDays}');
    ref.read(settingsRepositoryProvider).load().then((settings) {
      if (!mounted) return;
      _lowStock.text = '${settings.lowStockThreshold}';
      _expiryDays.text = '${settings.expiryWarningDays}';
    });
  }

  @override
  void dispose() {
    _lowStock.dispose();
    _expiryDays.dispose();
    super.dispose();
  }

  String? _positive(String? value) {
    final number = int.tryParse(value?.trim() ?? '');
    return number == null || number <= 0 ? AppStrings.invalidNumber : null;
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _saved = false;
    });
    await ref
        .read(settingsRepositoryProvider)
        .save(
          StoreSettings(
            lowStockThreshold: int.parse(_lowStock.text.trim()),
            expiryWarningDays: int.parse(_expiryDays.text.trim()),
          ),
        );
    if (mounted) {
      setState(() {
        _saving = false;
        _saved = true;
      });
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showConfirmDialog(
      context,
      title: AppStrings.signOut,
      message: AppStrings.signOutMessage,
      confirmLabel: AppStrings.signOut,
    );
    if (!confirmed) return;
    await ref.read(authRepositoryProvider).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final email = ref.watch(authUserProvider).value?.email ?? '';
    const gap = SizedBox(height: AppSpacing.lg);
    final digits = [FilteringTextInputFormatter.digitsOnly];

    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AppStrings.settings, style: textTheme.headlineSmall),
              gap,
              AppCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        AppStrings.stockAlerts,
                        style: textTheme.titleMedium,
                      ),
                      gap,
                      AppTextField(
                        controller: _lowStock,
                        label: AppStrings.lowStockLevel,
                        keyboardType: TextInputType.number,
                        inputFormatters: digits,
                        validator: _positive,
                        enabled: !_saving,
                      ),
                      gap,
                      AppTextField(
                        controller: _expiryDays,
                        label: AppStrings.expiryWarningDays,
                        keyboardType: TextInputType.number,
                        inputFormatters: digits,
                        validator: _positive,
                        enabled: !_saving,
                      ),
                      gap,
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _saved ? AppStrings.saved : '',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.success,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: _buttonWidth,
                            child: PrimaryButton(
                              label: AppStrings.save,
                              isLoading: _saving,
                              onPressed: _save,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              gap,
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(AppStrings.account, style: textTheme.titleMedium),
                    gap,
                    Text(AppStrings.signedInAs, style: textTheme.bodySmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(email, style: textTheme.titleSmall),
                    gap,
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: _signOut,
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text(AppStrings.signOut),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.border),
                          enabledMouseCursor: SystemMouseCursors.click,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

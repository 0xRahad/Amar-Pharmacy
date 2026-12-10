import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../core/localization/translator.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_segmented_toggle.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/providers/dashboard_provider.dart';
import '../../../data/repositories/sync_repository.dart';

import 'package:intl/intl.dart';

import '../../../shared/widgets/app_text.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const double _splitWidth = 820;
  static const double _buttonWidth = 160;
  static const double _actionHeight = AppSpacing.buttonHeight;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _lowStock;
  late final TextEditingController _expiryDays;
  late final TextEditingController _tablets;
  late final TextEditingController _currency;

  bool _saving = false;
  bool _saved = false;
  bool _syncing = false;
  String? _syncMessage;
  bool _syncOk = true;
  bool _deletingAccount = false;
  String? _accountError;

  @override
  void initState() {
    super.initState();
    const defaults = StoreSettings();
    _lowStock = TextEditingController(text: '${defaults.lowStockThreshold}');
    _expiryDays = TextEditingController(text: '${defaults.expiryWarningDays}');
    _tablets = TextEditingController(
      text: '${defaults.defaultTabletsPerStrip}',
    );
    _currency = TextEditingController(text: defaults.currencySymbol);
    ref.read(settingsRepositoryProvider).load().then((settings) {
      if (!mounted) return;
      _lowStock.text = '${settings.lowStockThreshold}';
      _expiryDays.text = '${settings.expiryWarningDays}';
      _tablets.text = '${settings.defaultTabletsPerStrip}';
      _currency.text = settings.currencySymbol;
    });
  }

  @override
  void dispose() {
    _lowStock.dispose();
    _expiryDays.dispose();
    _tablets.dispose();
    _currency.dispose();
    super.dispose();
  }

  String? _positive(String? value) {
    final number = int.tryParse(value?.trim() ?? '');
    return number == null || number <= 0 ? AppStrings.invalidNumber : null;
  }

  String? _required(String? value) =>
      (value?.trim().isEmpty ?? true) ? AppStrings.fieldRequired : null;

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _saved = false;
    });
    final current = await ref.read(settingsRepositoryProvider).load();
    await ref
        .read(settingsRepositoryProvider)
        .save(
          current.copyWith(
            lowStockThreshold: int.parse(_lowStock.text.trim()),
            expiryWarningDays: int.parse(_expiryDays.text.trim()),
            defaultTabletsPerStrip: int.parse(_tablets.text.trim()),
            currencySymbol: _currency.text.trim(),
          ),
        );
    ref.invalidate(dashboardProvider);
    if (mounted) {
      setState(() {
        _saving = false;
        _saved = true;
      });
    }
  }

  Future<void> _runSync(Future<String?> Function() task, String success) async {
    if (_syncing) return;
    setState(() {
      _syncing = true;
      _syncMessage = null;
    });
    String? error;
    try {
      error = await task();
    } on PostgrestException catch (e) {
      error = e.code == '42P01' || e.code == 'PGRST205'
          ? AppStrings.syncSetupMissing
          : e.message;
    } catch (_) {
      error = AppStrings.syncFailed;
    }
    if (!mounted) return;
    setState(() {
      _syncing = false;
      _syncOk = error == null;
      _syncMessage = error ?? success;
    });
  }

  Future<void> _sync() => _runSync(() async {
    await ref.read(syncRepositoryProvider).upload();
    await ref.read(settingsRepositoryProvider).markSynced(DateTime.now());
    return null;
  }, AppStrings.syncComplete);

  Future<void> _restore() async {
    final confirmed = await showConfirmDialog(
      context,
      title: AppStrings.restoreCloud,
      message: AppStrings.restoreMessage,
      confirmLabel: AppStrings.restoreCloud,
    );
    if (!confirmed) return;
    await _runSync(() async {
      final result = await ref.read(syncRepositoryProvider).restore();
      switch (result) {
        case RestoreResult.noBackup:
          return AppStrings.noBackup;
        case RestoreResult.versionMismatch:
          return AppStrings.backupVersionMismatch;
        case RestoreResult.restored:
          ref.invalidate(dashboardProvider);
          return null;
      }
    }, AppStrings.restoreDone);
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

  Future<void> _deleteAccount() async {
    if (_deletingAccount) return;
    final confirmed = await showConfirmDialog(
      context,
      title: AppStrings.deleteAccount,
      message: AppStrings.deleteAccountMessage,
      confirmLabel: AppStrings.deleteAccount,
    );
    if (!confirmed) return;
    setState(() {
      _deletingAccount = true;
      _accountError = null;
    });
    try {
      await ref.read(accountRepositoryProvider).deleteAccount();
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        _deletingAccount = false;
        _accountError = error.code == 'PGRST202' || error.code == '42883'
            ? AppStrings.deleteAccountSetupMissing
            : AppStrings.deleteAccountFailed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _deletingAccount = false;
        _accountError = AppStrings.deleteAccountFailed;
      });
    }
  }

  String _lastSynced(DateTime? time) => time == null
      ? tr(AppStrings.neverSynced)
      : DateFormat('dd MMM yyyy, hh:mm a').format(time);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final email = ref.watch(authUserProvider).value?.email ?? '';
    final settings = ref.watch(settingsProvider).value ?? const StoreSettings();
    const gap = SizedBox(height: AppSpacing.lg);
    final digits = [FilteringTextInputFormatter.digitsOnly];
    final languages = AppLanguage.values;

    final general = AppCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(AppStrings.general, style: textTheme.titleMedium),
            gap,
            Row(
              children: [
                Expanded(
                  child: Text(AppStrings.language, style: textTheme.bodyMedium),
                ),
                AppSegmentedToggle(
                  options: [for (final l in languages) l.label],
                  selectedIndex: languages.indexOf(settings.language),
                  onChanged: (index) => ref
                      .read(settingsRepositoryProvider)
                      .setLanguage(languages[index]),
                ),
              ],
            ),
            gap,
            AppTextField(
              controller: _currency,
              label: AppStrings.currencySymbol,
              validator: _required,
              enabled: !_saving,
            ),
            gap,
            AppTextField(
              controller: _tablets,
              label: AppStrings.defaultTabletsPerStrip,
              keyboardType: TextInputType.number,
              inputFormatters: digits,
              validator: _positive,
              enabled: !_saving,
            ),
            gap,
            Text(AppStrings.stockAlerts, style: textTheme.titleMedium),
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
    );
    final cloud = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.cloudSync, style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(AppStrings.syncHint, style: textTheme.bodySmall),
          gap,
          Text(
            '${tr(AppStrings.lastSynced)}: ${_lastSynced(settings.lastSyncedAt)}',
            style: textTheme.bodyMedium,
          ),
          if (_syncMessage != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              _syncMessage!,
              style: textTheme.bodySmall?.copyWith(
                color: _syncOk ? AppColors.success : AppColors.error,
              ),
            ),
          ],
          gap,
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              SizedBox(
                width: _buttonWidth,
                height: _actionHeight,
                child: PrimaryButton(
                  label: AppStrings.syncNow,
                  isLoading: _syncing,
                  onPressed: _sync,
                ),
              ),
              SizedBox(
                height: _actionHeight,
                child: OutlinedButton.icon(
                  onPressed: _syncing ? null : _restore,
                  icon: const Icon(Icons.cloud_download_outlined, size: 18),
                  label: const Text(AppStrings.restoreCloud),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, _actionHeight),
                    side: const BorderSide(color: AppColors.border),
                    enabledMouseCursor: SystemMouseCursors.click,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    final account = AppCard(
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
          const Divider(height: AppSpacing.xl),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _deletingAccount ? null : _deleteAccount,
              icon: const Icon(Icons.delete_forever_outlined, size: 18),
              label: const Text(AppStrings.deleteAccount),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
                enabledMouseCursor: SystemMouseCursors.click,
              ),
            ),
          ),
          if (_accountError != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              _accountError!,
              style: textTheme.bodySmall?.copyWith(color: AppColors.error),
            ),
          ],
        ],
      ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.settings, style: textTheme.headlineSmall),
          gap,
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < _splitWidth) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [general, gap, cloud, gap, account],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: general),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [cloud, gap, account],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

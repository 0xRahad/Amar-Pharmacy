import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/fade_slide_in.dart';
import '../../../shared/widgets/primary_button.dart';
import '../providers/auth_provider.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../core/localization/translator.dart';
import '../../../data/providers.dart';
import '../../../shared/widgets/app_segmented_toggle.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  static const double _logoSize = 260;
  static const double _logoVisibleHeight = 0.62;
  static const double _formWidth = 340;
  static const int _minPasswordLength = 6;
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _signUpMode = false;
  bool _loading = false;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return AppStrings.emailRequired;
    if (!_emailPattern.hasMatch(text)) return AppStrings.emailInvalid;
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return AppStrings.passwordRequired;
    if (_signUpMode && value.length < _minPasswordLength) {
      return AppStrings.passwordTooShort;
    }
    return null;
  }

  void _toggleMode() {
    setState(() {
      _signUpMode = !_signUpMode;
      _message = null;
    });
    _formKey.currentState?.reset();
  }

  void _show(String message, {required bool error}) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _isError = error;
    });
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _message = null;
    });

    final repository = ref.read(authRepositoryProvider);
    final email = _email.text.trim();
    final password = _password.text;

    try {
      if (_signUpMode) {
        final response = await repository.signUp(
          email: email,
          password: password,
        );
        if (response.session == null) {
          _show(AppStrings.signUpSuccess, error: false);
          if (mounted) {
            setState(() => _signUpMode = false);
            _password.clear();
          }
        }
      } else {
        await repository.signIn(email: email, password: password);
      }
    } on AuthException catch (error) {
      _show(
        _signUpMode ? error.message : AppStrings.invalidCredentials,
        error: true,
      );
    } catch (_) {
      _show(AppStrings.signInFailed, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Stack(
        children: [
          Align(
            alignment: const Alignment(0, -0.35),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: FadeSlideIn(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRect(
                      child: Align(
                        alignment: Alignment.center,
                        heightFactor: _logoVisibleHeight,
                        child: Image.asset(
                          AppAssets.logo,
                          width: _logoSize,
                          height: _logoSize,
                          cacheWidth: _logoSize.round() * 3,
                          cacheHeight: _logoSize.round() * 3,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      AppStrings.appSubtitle,
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    SizedBox(
                      width: _formWidth,
                      child: AutofillGroup(
                        child: Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              AppTextField(
                                controller: _email,
                                label: AppStrings.email,
                                icon: Icons.mail_outline_rounded,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.email],
                                validator: _validateEmail,
                                enabled: !_loading,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              AppTextField(
                                controller: _password,
                                label: AppStrings.password,
                                icon: Icons.lock_outline_rounded,
                                obscure: true,
                                textInputAction: TextInputAction.done,
                                autofillHints: [
                                  _signUpMode
                                      ? AutofillHints.newPassword
                                      : AutofillHints.password,
                                ],
                                validator: _validatePassword,
                                onSubmitted: (_) => _submit(),
                                enabled: !_loading,
                              ),
                              AnimatedSize(
                                duration: AppMotion.fast,
                                curve: AppMotion.emphasized,
                                child: _message == null
                                    ? const SizedBox(width: double.infinity)
                                    : Padding(
                                        padding: const EdgeInsets.only(
                                          top: AppSpacing.md,
                                        ),
                                        child: Text(
                                          _message!,
                                          textAlign: TextAlign.center,
                                          style: textTheme.bodySmall?.copyWith(
                                            color: _isError
                                                ? AppColors.error
                                                : AppColors.success,
                                          ),
                                        ),
                                      ),
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              PrimaryButton(
                                label: _signUpMode
                                    ? AppStrings.createAccount
                                    : AppStrings.signIn,
                                isLoading: _loading,
                                onPressed: _submit,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _signUpMode
                                        ? AppStrings.haveAccount
                                        : AppStrings.noAccount,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _loading ? null : _toggleMode,
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.forest,
                                      textStyle: textTheme.labelLarge,
                                    ),
                                    child: Text(
                                      _signUpMode
                                          ? AppStrings.signIn
                                          : AppStrings.signUp,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: AppSpacing.xl,
            child: Center(
              child: AppSegmentedToggle(
                options: [for (final l in AppLanguage.values) l.label],
                selectedIndex: AppLanguage.values.indexOf(
                  ref.watch(languageProvider),
                ),
                onChanged: (index) => ref
                    .read(settingsRepositoryProvider)
                    .setLanguage(AppLanguage.values[index]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

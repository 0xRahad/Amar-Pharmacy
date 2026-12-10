import 'dart:ui' show AppExitResponse;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/localization/translator.dart';
import '../core/strings/app_strings.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_theme.dart';
import '../data/providers.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/auth/screens/sign_in_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/splash/screens/splash_screen.dart';
import '../shared/widgets/app_title_bar.dart';
import 'app_initializer.dart';

class AmarPharmacyApp extends ConsumerStatefulWidget {
  const AmarPharmacyApp({super.key});

  @override
  ConsumerState<AmarPharmacyApp> createState() => _AmarPharmacyAppState();
}

class _AmarPharmacyAppState extends ConsumerState<AmarPharmacyApp> {
  bool _initialized = false;
  Object? _initError;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onExitRequested: _onExitRequested);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<AppExitResponse> _onExitRequested() async {
    await ref.read(databaseCloseProvider)();
    return AppExitResponse.exit;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final inShell = _initialized && ref.watch(authUserProvider).value != null;

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (context, child) => Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.only(
                top: inShell ? 0 : AppSpacing.titleBarHeight,
              ),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          Positioned(
            top: 0,
            left: inShell ? AppSpacing.sidebarWidth : 0,
            right: 0,
            child: AppTitleBar(),
          ),
        ],
      ),
      home: AnimatedSwitcher(
        duration: AppMotion.slow,
        switchInCurve: AppMotion.standard,
        switchOutCurve: AppMotion.standard,
        child: _initialized
            ? _authenticated()
            : _initError != null
            ? _initFailure()
            : SplashScreen(
                key: const ValueKey('splash'),
                ready: ref.read(appInitProvider.future),
                onComplete: () => setState(() => _initialized = true),
                onError: (error) => setState(() => _initError = error),
              ),
      ),
    );
  }

  Widget _initFailure() {
    return Scaffold(
      key: const ValueKey('init-failure'),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              tr(AppStrings.somethingWentWrong),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () {
                setState(() => _initError = null);
                ref.invalidate(appInitProvider);
              },
              child: Text(tr(AppStrings.retry)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _authenticated() {
    final user = ref.watch(authUserProvider);
    if (user.isLoading) {
      return const Scaffold(key: ValueKey('loading'), body: SizedBox.shrink());
    }
    if (user.value == null) {
      return SignInScreen();
    }
    return HomeScreen();
  }
}

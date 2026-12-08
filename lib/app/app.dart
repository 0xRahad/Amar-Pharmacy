import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../features/splash/screens/splash_screen.dart';
import 'router.dart';

class AmarPharmacyApp extends ConsumerStatefulWidget {
  const AmarPharmacyApp({super.key});

  @override
  ConsumerState<AmarPharmacyApp> createState() => _AmarPharmacyAppState();
}

class _AmarPharmacyAppState extends ConsumerState<AmarPharmacyApp> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: SplashScreen(
          onComplete: () {
            if (mounted) {
              setState(() => _showSplash = false);
            }
          },
        ),
      );
    }

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: appRouter,
    );
  }
}

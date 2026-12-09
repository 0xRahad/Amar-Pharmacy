import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_theme.dart';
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

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (context, child) => Column(
        children: [
          const AppTitleBar(),
          Expanded(child: child ?? const SizedBox.shrink()),
        ],
      ),
      home: AnimatedSwitcher(
        duration: AppMotion.slow,
        switchInCurve: AppMotion.standard,
        switchOutCurve: AppMotion.standard,
        child: _initialized
            ? const Scaffold(key: ValueKey('root'), body: SizedBox.shrink())
            : SplashScreen(
                key: const ValueKey('splash'),
                ready: ref.read(appInitProvider.future),
                onComplete: () => setState(() => _initialized = true),
              ),
      ),
    );
  }
}

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'app/app.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_colors.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();

  if (Platform.isWindows || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    await windowManager.waitUntilReadyToShow(
      const WindowOptions(
        size: AppConstants.initialWindowSize,
        minimumSize: AppConstants.minWindowSize,
        center: true,
        title: AppConstants.appName,
        titleBarStyle: TitleBarStyle.hidden,
        windowButtonVisibility: false,
        backgroundColor: AppColors.background,
      ),
      () async {
        await windowManager.show();
        await windowManager.focus();
      },
    );
    windowManager.addListener(_CloseGuard(container));
    await windowManager.setPreventClose(true);
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const AmarPharmacyApp(),
    ),
  );
}

class _CloseGuard with WindowListener {
  _CloseGuard(this._container);

  final ProviderContainer _container;
  bool _closing = false;

  @override
  Future<void> onWindowClose() async {
    if (_closing) return;
    _closing = true;
    await _container.read(databaseCloseProvider)();
    await windowManager.setPreventClose(false);
    await windowManager.close();
  }
}

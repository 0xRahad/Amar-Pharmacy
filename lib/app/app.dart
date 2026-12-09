import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../shared/widgets/app_title_bar.dart';

class AmarPharmacyApp extends ConsumerWidget {
  const AmarPharmacyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      home: const Scaffold(body: SizedBox.shrink()),
    );
  }
}

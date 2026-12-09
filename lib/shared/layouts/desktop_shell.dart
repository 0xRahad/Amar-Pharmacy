import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

class DesktopShell extends StatelessWidget {
  const DesktopShell({
    super.key,
    required this.sidebar,
    this.topBar,
    required this.child,
  });

  final Widget sidebar;
  final Widget? topBar;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Row(
        children: [
          sidebar,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.titleBarHeight + AppSpacing.sm,
                left: AppSpacing.lg,
                right: AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (topBar != null) ...[
                    topBar!,
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  Expanded(child: child),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

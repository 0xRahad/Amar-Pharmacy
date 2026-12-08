import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../widgets/app_sidebar.dart';
import '../widgets/fade_slide_in.dart';

class DesktopShell extends StatelessWidget {
  const DesktopShell({
    super.key,
    required this.items,
    required this.selectedId,
    required this.onSelected,
    required this.title,
    required this.child,
    this.actions = const [],
    this.sidebarFooter,
  });

  final List<SidebarItem> items;
  final String selectedId;
  final ValueChanged<String> onSelected;
  final String title;
  final Widget child;
  final List<Widget> actions;
  final Widget? sidebarFooter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          AppSidebar(
            items: items,
            selectedId: selectedId,
            onSelected: onSelected,
            footer: sidebarFooter,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pagePadding,
                    vertical: AppSpacing.lg,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    border: Border(
                      bottom: BorderSide(color: AppColors.divider),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: AppMotion.fast,
                          switchInCurve: AppMotion.emphasized,
                          switchOutCurve: AppMotion.emphasized,
                          child: Text(
                            title,
                            key: ValueKey(title),
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                      ),
                      ...actions,
                    ],
                  ),
                ),
                Expanded(
                  child: ColoredBox(
                    color: AppColors.surface,
                    child: FadeSlideIn(
                      key: ValueKey(selectedId),
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

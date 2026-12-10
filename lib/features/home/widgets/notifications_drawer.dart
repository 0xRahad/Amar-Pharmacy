import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/alert_list.dart';
import '../../../shared/widgets/app_text.dart';
import '../../../shared/widgets/empty_view.dart';
import '../../../shared/widgets/icon_action_button.dart';
import '../../../shared/widgets/loading_view.dart';
import '../providers/dashboard_provider.dart';
import '../utils/alert_items.dart';

Future<void> showNotificationsDrawer(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: AppStrings.notifications,
    barrierColor: Colors.black26,
    transitionDuration: AppMotion.normal,
    pageBuilder: (_, _, _) => const _NotificationsDrawer(),
    transitionBuilder: (_, animation, _, child) => SlideTransition(
      position: animation.drive(
        Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).chain(CurveTween(curve: AppMotion.enter)),
      ),
      child: child,
    ),
  );
}

class _NotificationsDrawer extends ConsumerWidget {
  const _NotificationsDrawer();

  static const double _width = 420;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.titleBarHeight),
        child: Material(
          color: AppColors.canvas,
          child: SizedBox(
            width: _width,
            height: double.infinity,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppStrings.notifications,
                          style: textTheme.titleLarge,
                        ),
                      ),
                      IconActionButton(
                        icon: Icons.close_rounded,
                        tooltip: AppStrings.close,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Expanded(
                    child: ref
                        .watch(dashboardProvider)
                        .when(
                          loading: () => const LoadingView(),
                          error: (_, _) => const EmptyView(
                            message: AppStrings.somethingWentWrong,
                          ),
                          data: (data) => data.alertCount == 0
                              ? const EmptyView(
                                  message: AppStrings.nothingToShow,
                                )
                              : ListView(
                                  children: [
                                    if (data.expiring.isNotEmpty)
                                      AlertList(
                                        title: AppStrings.expiringSoon,
                                        icon: Icons.hourglass_bottom_rounded,
                                        items: data.expiring
                                            .map(AlertItems.expiring)
                                            .toList(),
                                      ),
                                    if (data.expiring.isNotEmpty &&
                                        data.lowStock.isNotEmpty)
                                      const SizedBox(height: AppSpacing.lg),
                                    if (data.lowStock.isNotEmpty)
                                      AlertList(
                                        title: AppStrings.lowStock,
                                        icon: Icons.inventory_outlined,
                                        iconColor: AppColors.error,
                                        items: data.lowStock
                                            .map(AlertItems.lowStock)
                                            .toList(),
                                      ),
                                  ],
                                ),
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

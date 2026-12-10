import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'app_card.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.rows = 8});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Skeletonizer(
        effect: const ShimmerEffect(
          baseColor: AppColors.surface,
          highlightColor: AppColors.background,
          duration: Duration(milliseconds: 1400),
        ),
        child: ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          itemCount: rows,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (_, _) => AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Bone.square(
                  size: 40,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                const SizedBox(width: AppSpacing.lg),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Bone.text(words: 3),
                      SizedBox(height: AppSpacing.sm),
                      Bone.text(words: 2, fontSize: 12),
                    ],
                  ),
                ),
                const Bone.text(words: 1),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

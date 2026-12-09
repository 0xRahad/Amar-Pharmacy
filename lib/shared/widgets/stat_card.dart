import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import 'app_card.dart';
import 'fade_slide_in.dart';
import 'app_text.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.caption,
    this.trend,
    this.trendPositive = true,
    this.showTrendIcon = true,
    this.highlighted = false,
    this.delay = Duration.zero,
  });

  final String label;
  final String value;
  final IconData icon;
  final String caption;
  final String? trend;
  final bool trendPositive;
  final bool showTrendIcon;
  final bool highlighted;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final titleColor = highlighted
        ? AppColors.textOnDarkMuted
        : AppColors.textSecondary;
    final valueColor = highlighted
        ? AppColors.textOnDark
        : AppColors.textPrimary;

    return FadeSlideIn(
      delay: delay,
      child: AppCard(
        color: highlighted ? AppColors.pine : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: highlighted ? AppColors.lime : AppColors.accentTrack,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  child: Icon(icon, size: 20, color: AppColors.forest),
                ),
                const Spacer(),
                if (trend != null)
                  _TrendBadge(
                    label: trend!,
                    positive: trendPositive,
                    showIcon: showTrendIcon,
                    onDark: highlighted,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              label,
              style: textTheme.bodyMedium?.copyWith(color: titleColor),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              value,
              style: AppTypography.metric.copyWith(color: valueColor),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              caption,
              style: textTheme.bodySmall?.copyWith(color: titleColor),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendBadge extends StatelessWidget {
  const _TrendBadge({
    required this.label,
    required this.positive,
    required this.showIcon,
    required this.onDark,
  });

  final String label;
  final bool positive;
  final bool showIcon;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final foreground = onDark
        ? AppColors.forest
        : positive
        ? AppColors.success
        : AppColors.error;
    final background = onDark
        ? AppColors.lime
        : foreground.withValues(alpha: 0.12);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(
              positive
                  ? Icons.trending_up_rounded
                  : Icons.trending_down_rounded,
              size: 14,
              color: foreground,
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

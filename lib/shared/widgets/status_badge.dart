import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'app_text.dart';

enum StatusBadgeTone { success, warning, error, info, neutral, accent }

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = StatusBadgeTone.neutral,
  });

  final String label;
  final StatusBadgeTone tone;

  Color get _foreground {
    return switch (tone) {
      StatusBadgeTone.success => AppColors.success,
      StatusBadgeTone.warning => AppColors.warning,
      StatusBadgeTone.error => AppColors.error,
      StatusBadgeTone.info => AppColors.info,
      StatusBadgeTone.accent => AppColors.pine,
      StatusBadgeTone.neutral => AppColors.textSecondary,
    };
  }

  Color get _background {
    return _foreground.withValues(alpha: 0.12);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: _foreground, fontWeight: FontWeight.w600),
      ),
    );
  }
}

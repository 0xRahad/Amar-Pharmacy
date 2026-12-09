import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/strings/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'app_card.dart';
import 'status_badge.dart';
import 'app_text.dart';

class AlertListItem {
  const AlertListItem({
    required this.title,
    required this.subtitle,
    required this.badge,
    this.tone = StatusBadgeTone.neutral,
  });

  final String title;
  final String subtitle;
  final String badge;
  final StatusBadgeTone tone;
}

class AlertList extends StatelessWidget {
  const AlertList({
    super.key,
    required this.title,
    required this.icon,
    required this.items,
    this.iconColor = AppColors.warning,
  });

  final String title;
  final IconData icon;
  final List<AlertListItem> items;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(title, style: textTheme.titleMedium)),
              StatusBadge(label: '${items.length}', tone: StatusBadgeTone.info),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(
                child: Text(
                  AppStrings.nothingToShow,
                  style: textTheme.bodySmall,
                ),
              ),
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              _AlertRow(item: items[i]),
            ],
        ],
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.item});

  final AlertListItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: textTheme.titleSmall,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  style: textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          StatusBadge(label: item.badge, tone: item.tone),
        ],
      ),
    );
  }
}

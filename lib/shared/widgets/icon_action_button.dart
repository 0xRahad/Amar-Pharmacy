import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/localization/translator.dart';

class IconActionButton extends StatefulWidget {
  const IconActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.size = 36,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;
  final double size;

  @override
  State<IconActionButton> createState() => _IconActionButtonState();
}

class _IconActionButtonState extends State<IconActionButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? AppColors.textSecondary;

    return Tooltip(
      message: tr(widget.tooltip),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.emphasized,
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: _hovered ? AppColors.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          ),
          child: IconButton(
            mouseCursor: SystemMouseCursors.click,
            onPressed: widget.onPressed,
            icon: Icon(widget.icon, size: 18),
            color: _hovered ? AppColors.pine : color,
            padding: EdgeInsets.zero,
            splashRadius: widget.size / 2,
          ),
        ),
      ),
    );
  }
}

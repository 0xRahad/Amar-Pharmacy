import 'package:material_ui/material_ui.dart';

import '../../core/strings/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import 'primary_button.dart';

class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    required this.hintText,
    required this.newSaleLabel,
    required this.onNewSale,
    required this.onAlerts,
    this.alertCount = 0,
    this.onSearchChanged,
  });

  static const double _actionWidth = 176;

  final String hintText;
  final String newSaleLabel;
  final VoidCallback onNewSale;
  final VoidCallback onAlerts;
  final int alertCount;
  final ValueChanged<String>? onSearchChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSpacing.topBarHeight,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SearchField(hintText: hintText, onChanged: onSearchChanged),
          ),
          const SizedBox(width: AppSpacing.lg),
          _AlertBell(count: alertCount, onPressed: onAlerts),
          const SizedBox(width: AppSpacing.lg),
          SizedBox(
            width: _actionWidth,
            child: PrimaryButton(
              label: newSaleLabel,
              onPressed: onNewSale,
              leading: const Icon(Icons.add_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.hintText, this.onChanged});

  final String hintText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      borderSide: BorderSide.none,
    );

    return TextField(
      onChanged: onChanged,
      cursorColor: AppColors.forest,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.canvas,
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 22,
          color: AppColors.textSecondary,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: AppColors.forest, width: 1.2),
        ),
      ),
    );
  }
}

class _AlertBell extends StatefulWidget {
  const _AlertBell({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  State<_AlertBell> createState() => _AlertBellState();
}

class _AlertBellState extends State<_AlertBell> {
  static const double _size = 44;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppStrings.alerts,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: SizedBox(
            width: _size,
            height: _size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: AppMotion.fast,
                  curve: AppMotion.emphasized,
                  width: _size,
                  height: _size,
                  decoration: BoxDecoration(
                    color: _hovered ? AppColors.accentSoft : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    size: 22,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (widget.count > 0)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.rectangle,
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppSpacing.radiusPill),
                        ),
                      ),
                      child: Text(
                        '${widget.count}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import 'app_card.dart';
import 'app_text.dart';

class ChartBarData {
  const ChartBarData({required this.label, required this.value});

  final String label;
  final double value;
}

class SalesChart extends StatefulWidget {
  const SalesChart({
    super.key,
    required this.title,
    required this.periodLabel,
    required this.bars,
    required this.valueFormatter,
  });

  final String title;
  final String periodLabel;
  final List<ChartBarData> bars;
  final String Function(double value) valueFormatter;

  @override
  State<SalesChart> createState() => _SalesChartState();
}

class _SalesChartState extends State<SalesChart>
    with SingleTickerProviderStateMixin {
  static const double _labelHeight = 28;
  static const double _axisWidth = 44;
  static const double _bubbleWidth = 108;
  static const double _bubbleGap = 8;
  static const int _tickIntervals = 4;

  late final AnimationController _intro;
  int? _hovered;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(vsync: this, duration: AppMotion.slow * 2)
      ..forward();
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  double get _peak =>
      widget.bars.fold<double>(0, (peak, bar) => math.max(peak, bar.value));

  int get _peakIndex {
    var index = 0;
    for (var i = 1; i < widget.bars.length; i++) {
      if (widget.bars[i].value > widget.bars[index].value) index = i;
    }
    return index;
  }

  double get _axisMax {
    final peak = _peak;
    if (peak <= 0) return 1;
    final magnitude = math.pow(10, (math.log(peak) / math.ln10).floor());
    final step = magnitude / 2;
    var max = (peak / step).ceil() * step;
    if (max <= peak) max += step;
    return max.toDouble();
  }

  double _progress(int index, int count) {
    final start = (index / count) * 0.4;
    return Interval(
      start,
      start + 0.6,
      curve: AppMotion.emphasized,
    ).transform(_intro.value);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final axisMax = _axisMax;
    final compact = NumberFormat.compact();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(widget.title, style: textTheme.titleMedium)),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xs + 2,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(widget.periodLabel, style: textTheme.labelMedium),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: _axisWidth,
                  child: Column(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = _tickIntervals; i >= 0; i--)
                              Text(
                                compact.format(axisMax * i / _tickIntervals),
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: _labelHeight),
                    ],
                  ),
                ),
                Expanded(child: _buildBars(axisMax)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBars(double axisMax) {
    final bars = widget.bars;
    final count = bars.length;
    final selected = _hovered ?? _peakIndex;

    return LayoutBuilder(
      builder: (context, constraints) {
        final barsHeight = constraints.maxHeight - _labelHeight;
        final slot = constraints.maxWidth / count;

        return AnimatedBuilder(
          animation: _intro,
          builder: (context, _) {
            final selectedFill =
                bars[selected].value / axisMax * _progress(selected, count);

            return Stack(
              clipBehavior: Clip.none,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < count; i++)
                      Expanded(
                        child: _ChartBar(
                          label: bars[i].label,
                          fill: bars[i].value / axisMax * _progress(i, count),
                          selected: i == selected,
                          labelHeight: _labelHeight,
                          onHover: (hovering) =>
                              setState(() => _hovered = hovering ? i : null),
                        ),
                      ),
                  ],
                ),
                Positioned(
                  left: slot * (selected + 0.5) - _bubbleWidth / 2,
                  bottom: _labelHeight + barsHeight * selectedFill + _bubbleGap,
                  width: _bubbleWidth,
                  child: IgnorePointer(
                    child: Center(
                      child: _Bubble(
                        text: widget.valueFormatter(bars[selected].value),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ChartBar extends StatelessWidget {
  const _ChartBar({
    required this.label,
    required this.fill,
    required this.selected,
    required this.labelHeight,
    required this.onHover,
  });

  final String label;
  final double fill;
  final bool selected;
  final double labelHeight;
  final ValueChanged<bool> onHover;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => onHover(true),
      onExit: (_) => onHover(false),
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      heightFactor: fill.clamp(0.0, 1.0),
                      widthFactor: 1,
                      child: AnimatedContainer(
                        duration: AppMotion.fast,
                        decoration: BoxDecoration(
                          color: selected ? AppColors.lime : AppColors.pine,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: labelHeight,
            child: Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

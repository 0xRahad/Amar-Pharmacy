import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/constants/app_assets.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_text.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.ready,
    required this.onComplete,
    required this.onError,
  });

  final Future<void> ready;
  final VoidCallback onComplete;
  final ValueChanged<Object> onError;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const Duration _introDuration = Duration(milliseconds: 2400);
  static const Duration _floatDuration = Duration(milliseconds: 3600);
  static const Duration _loadDuration = Duration(milliseconds: 3000);
  static const double _barWidth = 220;
  static const double _barHeight = 4;
  static const double _logoSize = 200;
  static const double _bottomPadding = 48;

  static const List<_IconSpec> _specs = [
    _IconSpec(-0.82, -0.72, 56, -0.35, 0.85),
    _IconSpec(-0.50, -0.80, 40, 0.30, 0.55),
    _IconSpec(-0.15, -0.74, 48, -0.15, 0.75),
    _IconSpec(0.25, -0.82, 64, 0.40, 0.95),
    _IconSpec(0.62, -0.62, 42, -0.50, 0.60),
    _IconSpec(0.86, -0.78, 52, 0.25, 0.80),
    _IconSpec(-0.74, -0.20, 60, 0.45, 0.90),
    _IconSpec(0.80, -0.14, 38, -0.30, 0.50),
    _IconSpec(-0.60, 0.30, 44, -0.40, 0.65),
    _IconSpec(0.56, 0.28, 62, 0.20, 0.90),
    _IconSpec(-0.86, 0.62, 36, 0.35, 0.45),
    _IconSpec(0.84, 0.56, 50, -0.25, 0.70),
    _IconSpec(-0.32, 0.58, 54, 0.15, 0.80),
    _IconSpec(0.30, 0.62, 40, -0.45, 0.60),
  ];

  late final AnimationController _intro;
  late final AnimationController _float;
  late final AnimationController _load;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(vsync: this, duration: _introDuration);
    _float = AnimationController(vsync: this, duration: _floatDuration);
    _load = AnimationController(vsync: this, duration: _loadDuration);
    _run();
  }

  Future<void> _run() async {
    _intro.forward();
    _float.repeat();
    try {
      await Future.wait([_load.forward().orCancel, widget.ready]);
    } on TickerCanceled {
      return;
    } catch (error) {
      if (mounted) widget.onError(error);
      return;
    }
    if (mounted) widget.onComplete();
  }

  @override
  void dispose() {
    _intro.dispose();
    _float.dispose();
    _load.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) => SizedBox.expand(
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              AnimatedBuilder(
                animation: Listenable.merge([_intro, _float]),
                builder: (context, _) => Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    for (var i = 0; i < _specs.length; i++)
                      _scatterIcon(i, constraints.biggest),
                    _logo(),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: _bottomPadding),
                  child: _loader(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scatterIcon(int index, Size area) {
    final spec = _specs[index];
    final start = index * 0.03;
    final curve = Interval(
      start,
      start + 0.55,
      curve: Curves.easeOutCubic,
    ).transform(_intro.value);
    final fade = Interval(
      start,
      start + 0.3,
      curve: AppMotion.emphasized,
    ).transform(_intro.value);

    final target = Offset(spec.x * area.width / 2, spec.y * area.height / 2);
    final phase = _float.value * 2 * math.pi + index * 1.3;
    final floatY = math.sin(phase) * 7 * _intro.value;
    final floatX = math.cos(phase * 0.7) * 5 * _intro.value;
    final rotation =
        spec.rotation * curve + (1 - curve) * -1.2 + math.sin(phase) * 0.05;

    return Align(
      alignment: Alignment.center,
      child: Transform.translate(
        offset: Offset(target.dx * curve + floatX, target.dy * curve + floatY),
        child: Transform.rotate(
          angle: rotation,
          child: Transform.scale(
            scale: curve,
            child: Opacity(
              opacity: (spec.opacity * fade).clamp(0.0, 1.0),
              child: Image.asset(
                AppAssets.splashIcons[index % AppAssets.splashIcons.length],
                width: spec.size,
                height: spec.size,
                cacheWidth: spec.size.round() * 3,
                cacheHeight: spec.size.round() * 3,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _logo() {
    final t = const Interval(
      0.35,
      0.85,
      curve: AppMotion.enter,
    ).transform(_intro.value);

    return Opacity(
      opacity: t,
      child: Transform.scale(
        scale: 0.8 + 0.2 * t,
        child: Image.asset(
          AppAssets.logo,
          width: _logoSize,
          height: _logoSize,
          cacheWidth: _logoSize.round() * 3,
          cacheHeight: _logoSize.round() * 3,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }

  Widget _loader(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: _barWidth,
          height: _barHeight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_barHeight),
            child: AnimatedBuilder(
              animation: _load,
              builder: (context, _) => Stack(
                children: [
                  const ColoredBox(
                    color: AppColors.emeraldTrack,
                    child: SizedBox.expand(),
                  ),
                  FractionallySizedBox(
                    widthFactor: Curves.easeInOutCubic.transform(_load.value),
                    child: const ColoredBox(
                      color: AppColors.emerald,
                      child: SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          AppStrings.preparingWorkspace,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _IconSpec {
  const _IconSpec(this.x, this.y, this.size, this.rotation, this.opacity);

  final double x;
  final double y;
  final double size;
  final double rotation;
  final double opacity;
}

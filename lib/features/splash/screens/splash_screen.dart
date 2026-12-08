import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../data/local/app_database.dart';
import '../../../data/remote/supabase_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onComplete,
  });

  final VoidCallback onComplete;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _floatController;
  late final AnimationController _loaderController;
  late final AnimationController _exitController;

  late final Animation<double> _sceneFade;
  late final Animation<double> _ringsFade;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _loaderFade;
  late final Animation<double> _exitFade;

  late final Future<void> _introFuture;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    _loaderController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _exitController = AnimationController(
      vsync: this,
      duration: AppMotion.normal,
    );

    _sceneFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.22, curve: Curves.easeOutCubic),
    );
    _ringsFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.08, 0.45, curve: Curves.easeOut),
    );
    _logoFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.18, 0.55, curve: Curves.easeOutCubic),
    );
    _logoScale = Tween<double>(begin: 0.88, end: 1).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.18, 0.62, curve: Curves.easeOutCubic),
      ),
    );
    _loaderFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.55, 0.85, curve: Curves.easeOutCubic),
    );
    _exitFade = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInOutCubic),
    );

    _introFuture = _introController.forward().then((_) {
      if (!mounted) return;
      _floatController.repeat();
      _loaderController.repeat();
    });

    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await Future.wait<void>([
      _initialize(),
      _introFuture,
    ]);
    if (!mounted) return;

    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;

    await _exitController.forward();
    if (!mounted) return;

    widget.onComplete();
  }

  Future<void> _initialize() async {
    try {
      await AppDatabase.instance.init();

      if (AppConstants.supabaseUrl.isNotEmpty &&
          AppConstants.supabaseAnonKey.isNotEmpty) {
        await SupabaseService.init();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _introController.dispose();
    _floatController.dispose();
    _loaderController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final shortest = size.shortestSide;
    final stage = (shortest * 0.72).clamp(300.0, 480.0);
    final logoSize = (shortest * 0.34).clamp(180.0, 240.0);
    final orbitRadius = stage * 0.38;
    final bottomPad = math.max(40.0, size.height * 0.07);
    final ringSpread = _iconSpread(1);

    return Scaffold(
      backgroundColor: Colors.white,
      body: AnimatedBuilder(
        animation: Listenable.merge([
          _introController,
          _floatController,
          _loaderController,
          _exitController,
        ]),
        builder: (context, _) {
          return Opacity(
            opacity: (_sceneFade.value * _exitFade.value).clamp(0.0, 1.0),
            child: Stack(
              children: [
                const _AccentGlow(),
                Center(
                  child: SizedBox(
                    width: stage,
                    height: stage,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Opacity(
                          opacity: _ringsFade.value,
                          child: CustomPaint(
                            size: Size(stage, stage),
                            painter: _OrbitalRingsPainter(
                              progress: ringSpread,
                              pulse: _floatController.value,
                            ),
                          ),
                        ),
                        ...List.generate(AppAssets.splashIcons.length, (index) {
                          return _OrbitIcon(
                            asset: AppAssets.splashIcons[index],
                            index: index,
                            total: AppAssets.splashIcons.length,
                            radius: orbitRadius * _iconSpread(index),
                            intro: _introController.value,
                            float: _floatController.value,
                            iconSize: (stage * 0.095).clamp(36.0, 48.0),
                          );
                        }),
                        Transform.scale(
                          scale: _logoScale.value,
                          child: Opacity(
                            opacity: _logoFade.value,
                            child: Image.asset(
                              AppAssets.logo,
                              width: logoSize,
                              height: logoSize,
                              filterQuality: FilterQuality.high,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: bottomPad,
                  child: Opacity(
                    opacity: (_loaderFade.value * _exitFade.value)
                        .clamp(0.0, 1.0),
                    child: Center(
                      child: _SplashLoadingBar(
                        progress: _loaderController.value,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  double _iconSpread(int index) {
    final start = 0.16 + (index * 0.07);
    final end = (start + 0.38).clamp(0.0, 1.0);
    final t = ((_introController.value - start) / (end - start)).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(t);
  }
}

class _OrbitIcon extends StatelessWidget {
  const _OrbitIcon({
    required this.asset,
    required this.index,
    required this.total,
    required this.radius,
    required this.intro,
    required this.float,
    required this.iconSize,
  });

  final String asset;
  final int index;
  final int total;
  final double radius;
  final double intro;
  final double float;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final angle = (math.pi * 2 * index / total) - math.pi / 2;
    final start = 0.16 + (index * 0.07);
    final end = (start + 0.38).clamp(0.0, 1.0);
    final local = ((intro - start) / (end - start)).clamp(0.0, 1.0);
    final spread = Curves.easeOutCubic.transform(local);
    final appear = Curves.easeOut.transform(local);

    final floatPhase = (float * math.pi * 2) + (index * 0.9);
    final floatY = math.sin(floatPhase) * 4.5 * spread;
    final floatX = math.cos(floatPhase * 0.8) * 2.5 * spread;
    final rotation = ((1 - spread) * 0.35) + (math.sin(floatPhase) * 0.04);
    final scale = 0.72 + (0.28 * spread);

    final x = math.cos(angle) * radius + floatX;
    final y = math.sin(angle) * radius + floatY;

    return Transform.translate(
      offset: Offset(x, y),
      child: Transform.rotate(
        angle: rotation,
        child: Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: appear,
            child: SizedBox(
              width: iconSize,
              height: iconSize,
              child: Image.asset(
                asset,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccentGlow extends StatelessWidget {
  const _AccentGlow();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Container(
          width: 520,
          height: 520,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppColors.accent.withValues(alpha: 0.14),
                AppColors.accent.withValues(alpha: 0.05),
                Colors.white.withValues(alpha: 0),
              ],
              stops: const [0.0, 0.45, 1.0],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbitalRingsPainter extends CustomPainter {
  const _OrbitalRingsPainter({
    required this.progress,
    required this.pulse,
  });

  final double progress;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final base = size.shortestSide * 0.5;

    for (var i = 0; i < 3; i++) {
      final radius = (base * (0.42 + i * 0.18)) * (0.85 + (0.15 * progress));
      final breath = 1 + (math.sin((pulse * math.pi * 2) + i) * 0.008);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.accent.withValues(
          alpha: (0.10 - i * 0.02) * progress,
        );

      canvas.drawCircle(center, radius * breath, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitalRingsPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.pulse != pulse;
  }
}

class _SplashLoadingBar extends StatelessWidget {
  const _SplashLoadingBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    const barWidth = 168.0;
    const thumbWidth = 56.0;
    final travel = barWidth - thumbWidth;
    final x = Curves.easeInOut.transform(
          (math.sin((progress * math.pi * 2) - (math.pi / 2)) + 1) / 2,
        ) *
        travel;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: barWidth,
          height: 3,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: Stack(
              children: [
                const ColoredBox(
                  color: AppColors.accentTrack,
                  child: SizedBox.expand(),
                ),
                Positioned(
                  left: x,
                  top: 0,
                  bottom: 0,
                  width: thumbWidth,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          AppColors.accent,
                          AppColors.accent,
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          AppStrings.preparingWorkspace,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.1,
              ),
        ),
      ],
    );
  }
}

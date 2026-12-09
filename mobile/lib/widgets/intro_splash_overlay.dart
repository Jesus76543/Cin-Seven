import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../core/motion/cinema_motion.dart';
import '../core/theme/app_theme.dart';
import 'cin_seven_logo.dart';

class IntroSplashOverlay extends StatefulWidget {
  final VoidCallback onFinished;

  const IntroSplashOverlay({super.key, required this.onFinished});

  @override
  State<IntroSplashOverlay> createState() => _IntroSplashOverlayState();
}

class _IntroSplashOverlayState extends State<IntroSplashOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _enterController;
  late final AnimationController _sweepController;
  late final AnimationController _exitController;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  Timer? _autoDismissTimer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );
    _opacity = CurvedAnimation(
      parent: _enterController,
      curve: CinemaMotion.easeOut,
    );
    _scale = Tween<double>(begin: 0.93, end: 1.0).animate(
      CurvedAnimation(parent: _enterController, curve: CinemaMotion.easeOut),
    );
    _enterController.forward();

    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();

    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );

    _autoDismissTimer = Timer(const Duration(milliseconds: 2200), _dismiss);
  }

  Future<void> _dismiss() async {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    _autoDismissTimer?.cancel();
    if (!CinemaMotion.reducedMotion(context)) {
      await _exitController.forward();
    }
    if (mounted) widget.onFinished();
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _enterController.dispose();
    _sweepController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final exitCurve = CurvedAnimation(
      parent: _exitController,
      curve: CinemaMotion.easeOut,
    );

    return AnimatedBuilder(
      animation: Listenable.merge([_exitController, _sweepController]),
      builder: (context, child) {
        final exitOpacity = (1.0 - exitCurve.value).clamp(0.0, 1.0);
        final exitScale = 1.0 + exitCurve.value * 0.04;
        return Opacity(
          opacity: exitOpacity,
          child: Transform.scale(
            scale: exitScale,
            child: child,
          ),
        );
      },
      child: Material(
        color: Colors.transparent,
        child: GestureDetector(
          onTap: _dismiss,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFF07080C),
                  gradient: RadialGradient(
                    center: Alignment(0, -0.05),
                    radius: 0.78,
                    colors: [
                      Color(0x33F2384F),
                      Color(0xFF07080C),
                    ],
                  ),
                ),
              ),
              // Haz de proyector cruzando la cortina de apertura
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: _sweepController,
                  builder: (_, _) => CustomPaint(
                    painter: _IntroProjectorSweepPainter(
                      progress: _sweepController.value,
                    ),
                  ),
                ),
              ),
              Center(
                child: FadeTransition(
                  opacity: _opacity,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CinSevenMark(size: 118),
                        const SizedBox(height: 18),
                        Text(
                          'CIN SEVEN',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 3.8,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'TU CINE · TU NOCHE',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: const Color(0xFFC9C5CA),
                                    letterSpacing: 2.2,
                                  ),
                        ),
                        const SizedBox(height: 26),
                        CinemaPressable(
                          onTap: _dismiss,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.24),
                              ),
                              color: Colors.white.withValues(alpha: 0.06),
                            ),
                            child: const Text(
                              'Entrar',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: 40,
                          height: 2,
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.85),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.accent,
                                blurRadius: 10,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroProjectorSweepPainter extends CustomPainter {
  final double progress;

  const _IntroProjectorSweepPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final sweepX = size.width * (-0.2 + progress * 1.4);
    final beam = Path()
      ..moveTo(size.width * 0.5, 0)
      ..lineTo(sweepX - size.width * 0.28, size.height)
      ..lineTo(sweepX + size.width * 0.28, size.height)
      ..close();

    final fade = math.sin(progress * math.pi).clamp(0.0, 1.0);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.accent.withValues(alpha: 0.26 * fade),
          const Color(0xFFFFD8DE).withValues(alpha: 0.08 * fade),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(beam, paint);
  }

  @override
  bool shouldRepaint(covariant _IntroProjectorSweepPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

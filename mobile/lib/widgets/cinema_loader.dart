import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../core/motion/cinema_motion.dart';
import '../core/theme/app_theme.dart';

/// Loader nativo de carrete de película 35mm con halo carmesí pulsante.
class CinemaFilmReelLoader extends StatefulWidget {
  final double size;
  final String? label;
  final Color color;

  const CinemaFilmReelLoader({
    super.key,
    this.size = 44,
    this.label,
    this.color = AppColors.accent,
  });

  @override
  State<CinemaFilmReelLoader> createState() => _CinemaFilmReelLoaderState();
}

class _CinemaFilmReelLoaderState extends State<CinemaFilmReelLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (CinemaMotion.reducedMotion(context)) {
      _controller.stop();
      _controller.value = 0.25;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (_, _) {
            final pulse = 0.5 + 0.5 * math.sin(_controller.value * math.pi * 2);
            return Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.16 + pulse * 0.22),
                    blurRadius: 14 + pulse * 10,
                  ),
                ],
              ),
              child: Transform.rotate(
                angle: _controller.value * math.pi * 2,
                child: CustomPaint(
                  painter: _FilmReelPainter(
                    accent: widget.color,
                    rimColor: isDark ? Colors.white70 : const Color(0xFF34313C),
                  ),
                ),
              ),
            );
          },
        ),
        if (widget.label != null) ...[
          const SizedBox(height: 12),
          Text(
            widget.label!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  letterSpacing: 0.3,
                ),
          ),
        ],
      ],
    );
  }
}

class _FilmReelPainter extends CustomPainter {
  final Color accent;
  final Color rimColor;

  const _FilmReelPainter({required this.accent, required this.rimColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    // Aro exterior del carrete
    final rimPaint = Paint()
      ..color = rimColor.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius, rimPaint);

    // Arco de proyector luminoso giratorio
    final arcPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 1.15,
      false,
      arcPaint,
    );

    // 5 perforaciones clásicas del carrete 35mm
    final holePaint = Paint()..color = rimColor.withValues(alpha: 0.65);
    final holeOrbit = radius * 0.52;
    final holeRadius = radius * 0.17;
    for (var i = 0; i < 5; i++) {
      final angle = (i * 2 * math.pi / 5) - math.pi / 2;
      final offset = center +
          Offset(math.cos(angle) * holeOrbit, math.sin(angle) * holeOrbit);
      canvas.drawCircle(offset, holeRadius, holePaint);
    }

    // Eje central carmesí
    canvas.drawCircle(center, radius * 0.2, Paint()..color = accent);
    canvas.drawCircle(
      center,
      radius * 0.08,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _FilmReelPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.rimColor != rimColor;
}

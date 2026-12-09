import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Tokens de movimiento y primitivas cinematográficas nativas de CIN SEVEN.
class CinemaMotion {
  static const Curve easeOut = Cubic(0.23, 1.0, 0.32, 1.0);
  static const Curve easeInOut = Cubic(0.77, 0.0, 0.175, 1.0);
  static const Curve springOut = Curves.easeOutBack;

  static const Duration press = Duration(milliseconds: 115);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration cinematic = Duration(milliseconds: 480);

  /// Retorna true cuando el usuario o el entorno desactiva animaciones.
  static bool reducedMotion(BuildContext context) {
    final mq = MediaQuery.maybeOf(context);
    return (mq?.disableAnimations ?? false) || (mq?.accessibleNavigation ?? false);
  }

  /// Retraso orgánico decreciente (nunca uniforme) acotado a los primeros 6 elementos.
  static Duration organicStagger(int index) {
    const delaysMs = [0, 42, 76, 104, 128, 148];
    final clamped = index.clamp(0, delaysMs.length - 1);
    return Duration(milliseconds: delaysMs[clamped]);
  }
}

/// Botón/contenedor táctil con compresión física suave e interrumpible.
class CinemaPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool haptic;
  final BorderRadius? borderRadius;

  const CinemaPressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.955,
    this.haptic = true,
    this.borderRadius,
  });

  @override
  State<CinemaPressable> createState() => _CinemaPressableState();
}

class _CinemaPressableState extends State<CinemaPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = CinemaMotion.reducedMotion(context);
    final enabled = widget.onTap != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled
          ? (_) {
              _setPressed(true);
              if (widget.haptic) HapticFeedback.lightImpact();
            }
          : null,
      onTapUp: enabled ? (_) => _setPressed(false) : null,
      onTapCancel: enabled ? () => _setPressed(false) : null,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: (_pressed && !reduce) ? widget.pressedScale : 1.0,
        duration: CinemaMotion.press,
        curve: CinemaMotion.easeOut,
        child: AnimatedOpacity(
          opacity: _pressed ? 0.9 : 1.0,
          duration: CinemaMotion.press,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Entrada coreografiada GPU-composited (opacidad + micro-elevación + escala desde 0.96).
class CinemaReveal extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset slideOffset;
  final double startScale;

  const CinemaReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = CinemaMotion.medium,
    this.slideOffset = const Offset(0, 0.05),
    this.startScale = 0.965,
  });

  @override
  State<CinemaReveal> createState() => _CinemaRevealState();
}

class _CinemaRevealState extends State<CinemaReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  late final Animation<double> _scale;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: CinemaMotion.easeOut,
    );
    _opacity = curved;
    _slide = Tween<Offset>(begin: widget.slideOffset, end: Offset.zero)
        .animate(curved);
    _scale = Tween<double>(begin: widget.startScale, end: 1.0).animate(curved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (CinemaMotion.reducedMotion(context)) {
      _controller.value = 1.0;
      return;
    }
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (CinemaMotion.reducedMotion(context)) {
      return widget.child;
    }
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: ScaleTransition(
          scale: _scale,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Transición cinematográfica de página (fundido + zoom sutil + elevación simétrica).
class CinemaPageRoute<T> extends PageRouteBuilder<T> {
  CinemaPageRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 340),
          reverseTransitionDuration: const Duration(milliseconds: 260),
          pageBuilder: (context, _, _) => builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            if (CinemaMotion.reducedMotion(context)) {
              return FadeTransition(opacity: animation, child: child);
            }
            final curved = CurvedAnimation(
              parent: animation,
              curve: CinemaMotion.easeOut,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.04),
                  end: Offset.zero,
                ).animate(curved),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.965, end: 1.0).animate(curved),
                  child: child,
                ),
              ),
            );
          },
        );
}

/// Corazón de favoritos animado con rebote y destello radial carmesí al activar.
class FavoriteHeartButton extends StatefulWidget {
  final bool isFavorite;
  final VoidCallback onTap;
  final double size;
  final Color activeColor;

  const FavoriteHeartButton({
    super.key,
    required this.isFavorite,
    required this.onTap,
    this.size = 34,
    this.activeColor = AppColors.accent,
  });

  @override
  State<FavoriteHeartButton> createState() => _FavoriteHeartButtonState();
}

class _FavoriteHeartButtonState extends State<FavoriteHeartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _burstController;
  late final Animation<double> _popScale;

  @override
  void initState() {
    super.initState();
    _burstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _popScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.32)
            .chain(CurveTween(curve: CinemaMotion.easeOut)),
        weight: 42,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.32, end: 0.94)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 28,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.94, end: 1.0)
            .chain(CurveTween(curve: CinemaMotion.easeOut)),
        weight: 30,
      ),
    ]).animate(_burstController);
  }

  @override
  void didUpdateWidget(covariant FavoriteHeartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isFavorite && widget.isFavorite) {
      if (!CinemaMotion.reducedMotion(context)) {
        _burstController.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _burstController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        if (!widget.isFavorite && !CinemaMotion.reducedMotion(context)) {
          _burstController.forward(from: 0);
        }
        widget.onTap();
      },
      child: SizedBox(
        width: widget.size + 10,
        height: widget.size + 10,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _burstController,
              builder: (_, _) {
                if (_burstController.value == 0 || _burstController.value == 1) {
                  return const SizedBox.shrink();
                }
                return CustomPaint(
                  size: Size.square(widget.size + 10),
                  painter: _HeartBurstPainter(
                    progress: _burstController.value,
                    color: widget.activeColor,
                  ),
                );
              },
            ),
            AnimatedBuilder(
              animation: _popScale,
              builder: (_, child) => Transform.scale(
                scale: _burstController.isAnimating ? _popScale.value : 1.0,
                child: child,
              ),
              child: AnimatedContainer(
                duration: CinemaMotion.fast,
                curve: CinemaMotion.easeOut,
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.74),
                  border: Border.all(
                    color: widget.isFavorite
                        ? widget.activeColor.withValues(alpha: 0.85)
                        : Colors.white.withValues(alpha: 0.25),
                  ),
                  boxShadow: widget.isFavorite
                      ? [
                          BoxShadow(
                            color: widget.activeColor.withValues(alpha: 0.35),
                            blurRadius: 10,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  widget.isFavorite ? Icons.favorite : Icons.favorite_border,
                  size: widget.size * 0.5,
                  color: widget.isFavorite ? widget.activeColor : Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeartBurstPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _HeartBurstPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    final ringPaint = Paint()
      ..color = color.withValues(alpha: opacity * 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (1 - progress) * 2.2;
    canvas.drawCircle(center, (size.width * 0.25) + progress * (size.width * 0.28), ringPaint);

    final dotPaint = Paint()..color = color.withValues(alpha: opacity * 0.9);
    for (var i = 0; i < 6; i++) {
      final angle = (i * math.pi / 3) - math.pi / 6;
      final dist = (size.width * 0.28) + progress * (size.width * 0.22);
      final pos = center + Offset(math.cos(angle) * dist, math.sin(angle) * dist);
      canvas.drawCircle(pos, (1 - progress) * 2.2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HeartBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Punto luminoso pulsante estilo "EN VIVO / PROYECTOR ACTIVO".
class PulsingBeaconDot extends StatefulWidget {
  final Color color;
  final double size;

  const PulsingBeaconDot({
    super.key,
    this.color = AppColors.accent,
    this.size = 6,
  });

  @override
  State<PulsingBeaconDot> createState() => _PulsingBeaconDotState();
}

class _PulsingBeaconDotState extends State<PulsingBeaconDot>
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
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) {
        final v = _controller.value;
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color,
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.35 + v * 0.55),
                blurRadius: 6 + v * 8,
                spreadRadius: v * 1.5,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Selector segmentado de dos opciones con cápsula deslizante luminosa.
class CinemaSegmentedToggle extends StatelessWidget {
  final String leftLabel;
  final String rightLabel;
  final IconData? leftIcon;
  final IconData? rightIcon;
  final bool isRightSelected;
  final ValueChanged<bool> onChanged;

  const CinemaSegmentedToggle({
    super.key,
    required this.leftLabel,
    required this.rightLabel,
    this.leftIcon,
    this.rightIcon,
    required this.isRightSelected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduce = CinemaMotion.reducedMotion(context);
    final trackBg = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : const Color(0x141A1C26);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0x211A1C26);

    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final halfWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedAlign(
                duration: reduce ? Duration.zero : CinemaMotion.medium,
                curve: CinemaMotion.easeInOut,
                alignment: isRightSelected
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  width: halfWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF2384F), Color(0xFFC41E36)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.42),
                        blurRadius: 12,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _SegmentedOption(
                      label: leftLabel,
                      icon: leftIcon,
                      selected: !isRightSelected,
                      isDark: isDark,
                      onTap: () {
                        if (isRightSelected) {
                          HapticFeedback.selectionClick();
                          onChanged(false);
                        }
                      },
                    ),
                  ),
                  Expanded(
                    child: _SegmentedOption(
                      label: rightLabel,
                      icon: rightIcon,
                      selected: isRightSelected,
                      isDark: isDark,
                      onTap: () {
                        if (!isRightSelected) {
                          HapticFeedback.selectionClick();
                          onChanged(true);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SegmentedOption extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _SegmentedOption({
    required this.label,
    this.icon,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = selected
        ? Colors.white
        : (isDark ? const Color(0xFFB7B5BE) : const Color(0xFF54535D));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: textColor),
              const SizedBox(width: 6),
            ],
            AnimatedDefaultTextStyle(
              duration: CinemaMotion.fast,
              style: TextStyle(
                color: textColor,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ícono con flotación vertical suave para estados vacíos y hero de bienvenida.
class FloatingIcon extends StatefulWidget {
  final Widget child;
  final double amplitude;

  const FloatingIcon({super.key, required this.child, this.amplitude = 5.0});

  @override
  State<FloatingIcon> createState() => _FloatingIconState();
}

class _FloatingIconState extends State<FloatingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (CinemaMotion.reducedMotion(context)) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (_, child) {
        final t = Curves.easeInOutSine.transform(_controller.value);
        return Transform.translate(
          offset: Offset(0, (t - 0.5) * 2 * widget.amplitude),
          child: child,
        );
      },
    );
  }
}

/// Checkmark vectorial animado con dibujo progresivo del trazo para confirmaciones.
class AnimatedCinemaCheck extends StatefulWidget {
  final double size;
  final Color color;

  const AnimatedCinemaCheck({
    super.key,
    this.size = 54,
    this.color = const Color(0xFF65DCA5),
  });

  @override
  State<AnimatedCinemaCheck> createState() => _AnimatedCinemaCheckState();
}

class _AnimatedCinemaCheckState extends State<AnimatedCinemaCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (CinemaMotion.reducedMotion(context)) {
      _controller.value = 1.0;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, _) => CustomPaint(
          painter: _AnimatedCheckPainter(
            progress: CurvedAnimation(
              parent: _controller,
              curve: CinemaMotion.easeOut,
            ).value,
            color: widget.color,
          ),
        ),
      ),
    );
  }
}

class _AnimatedCheckPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _AnimatedCheckPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    final circleProgress = (progress / 0.55).clamp(0.0, 1.0);
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = color.withValues(alpha: 0.14 * circleProgress),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * circleProgress,
      false,
      Paint()
        ..color = color.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final checkProgress = ((progress - 0.38) / 0.62).clamp(0.0, 1.0);
    if (checkProgress > 0) {
      final p1 = Offset(size.width * 0.28, size.height * 0.52);
      final p2 = Offset(size.width * 0.44, size.height * 0.67);
      final p3 = Offset(size.width * 0.73, size.height * 0.36);

      final path = Path()..moveTo(p1.dx, p1.dy);
      if (checkProgress < 0.45) {
        final t = checkProgress / 0.45;
        path.lineTo(
          p1.dx + (p2.dx - p1.dx) * t,
          p1.dy + (p2.dy - p1.dy) * t,
        );
      } else {
        final t = (checkProgress - 0.45) / 0.55;
        path.lineTo(p2.dx, p2.dy);
        path.lineTo(
          p2.dx + (p3.dx - p2.dx) * t,
          p2.dy + (p3.dy - p2.dy) * t,
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedCheckPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

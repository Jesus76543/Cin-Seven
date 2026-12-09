import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/motion/cinema_motion.dart';
import '../core/theme/app_theme.dart';

class ProjectorNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badgeCount;

  const ProjectorNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badgeCount = 0,
  });
}

/// Barra de navegación cinematográfica donde un haz de proyector ilumina
/// suavemente la pestaña seleccionada con lente superior y motas de luz.
class CinemaProjectorNavbar extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<ProjectorNavItem> items;

  const CinemaProjectorNavbar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.items,
  });

  @override
  State<CinemaProjectorNavbar> createState() => _CinemaProjectorNavbarState();
}

class _CinemaProjectorNavbarState extends State<CinemaProjectorNavbar>
    with TickerProviderStateMixin {
  late final AnimationController _beamController;
  late final AnimationController _dustController;
  late Animation<double> _beamAnimation;
  double _currentBeamIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentBeamIndex = widget.selectedIndex.toDouble();
    _beamController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _beamAnimation = AlwaysStoppedAnimation(_currentBeamIndex);
    _beamController.addListener(() {
      _currentBeamIndex = _beamAnimation.value;
    });

    _dustController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (CinemaMotion.reducedMotion(context)) {
      _dustController.stop();
      _dustController.value = 0.25;
    } else if (!_dustController.isAnimating) {
      _dustController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant CinemaProjectorNavbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      final target = widget.selectedIndex.toDouble();
      if (CinemaMotion.reducedMotion(context)) {
        _beamController.stop();
        _currentBeamIndex = target;
        _beamAnimation = AlwaysStoppedAnimation(target);
      } else {
        _beamAnimation = Tween<double>(
          begin: _currentBeamIndex,
          end: target,
        ).animate(
          CurvedAnimation(
            parent: _beamController,
            curve: CinemaMotion.easeInOut,
          ),
        );
        _beamController.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _beamController.dispose();
    _dustController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final bgColor =
        isDark ? const Color(0xF70A0B10) : const Color(0xFAFFFFFF);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : const Color(0x1C1A1C26);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(top: BorderSide(color: borderColor)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SizedBox(
        height: 70,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Haz volumétrico del proyector + motas luminosas
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([
                        _beamController,
                        _dustController,
                      ]),
                      builder: (_, _) => CustomPaint(
                        painter: _ProjectorBeamPainter(
                          beamIndex: _currentBeamIndex,
                          itemCount: widget.items.length,
                          dustPhase: _dustController.value,
                          isDark: isDark,
                          reducedMotion: CinemaMotion.reducedMotion(context),
                        ),
                      ),
                    ),
                  ),
                ),

                // Destinos interactivos
                Row(
                  children: [
                    for (var i = 0; i < widget.items.length; i++)
                      Expanded(
                        child: _ProjectorNavButton(
                          item: widget.items[i],
                          selected: i == widget.selectedIndex,
                          isDark: isDark,
                          onTap: () {
                            if (i != widget.selectedIndex) {
                              HapticFeedback.selectionClick();
                            }
                            widget.onDestinationSelected(i);
                          },
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProjectorNavButton extends StatelessWidget {
  final ProjectorNavItem item;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _ProjectorNavButton({
    required this.item,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeIconColor =
        isDark ? Colors.white : AppColors.lightAccent;
    final inactiveIconColor =
        isDark ? const Color(0xFF7D7C86) : const Color(0xFF7B7C87);
    final activeLabelColor =
        isDark ? const Color(0xFFFFE6E9) : AppColors.lightAccent;
    final reduce = CinemaMotion.reducedMotion(context);

    return CinemaPressable(
      onTap: onTap,
      pressedScale: 0.92,
      haptic: false,
      child: Semantics(
        selected: selected,
        button: true,
        label: item.label,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSlide(
              offset: (selected && !reduce)
                  ? const Offset(0, -0.09)
                  : Offset.zero,
              duration: CinemaMotion.medium,
              curve: CinemaMotion.easeOut,
              child: AnimatedScale(
                scale: (selected && !reduce) ? 1.1 : 1.0,
                duration: CinemaMotion.medium,
                curve: CinemaMotion.easeOut,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    // Aura suave que proyecta la luz detrás del icono activo
                    AnimatedOpacity(
                      opacity: selected ? 1.0 : 0.0,
                      duration: CinemaMotion.medium,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.accent.withValues(
                                alpha: isDark ? 0.34 : 0.18,
                              ),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: CinemaMotion.fast,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.86, end: 1.0)
                              .animate(anim),
                          child: child,
                        ),
                      ),
                      child: Icon(
                        selected ? item.selectedIcon : item.icon,
                        key: ValueKey('${item.label}-$selected'),
                        size: 22,
                        color: selected ? activeIconColor : inactiveIconColor,
                        shadows: selected && isDark
                            ? [
                                Shadow(
                                  color: AppColors.accent.withValues(alpha: 0.85),
                                  blurRadius: 12,
                                ),
                              ]
                            : null,
                      ),
                    ),
                    if (item.badgeCount > 0)
                      Positioned(
                        top: -2,
                        right: -6,
                        child: AnimatedSwitcher(
                          duration: CinemaMotion.fast,
                          transitionBuilder: (child, anim) => ScaleTransition(
                            scale: anim,
                            child: child,
                          ),
                          child: Container(
                            key: ValueKey(item.badgeCount),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      AppColors.accent.withValues(alpha: 0.55),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: Text(
                              '${item.badgeCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: CinemaMotion.fast,
              curve: CinemaMotion.easeOut,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                letterSpacing: selected ? 0.25 : 0,
                color: selected ? activeLabelColor : inactiveIconColor,
                shadows: selected && isDark
                    ? [
                        Shadow(
                          color: AppColors.accent.withValues(alpha: 0.55),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
              child: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectorBeamPainter extends CustomPainter {
  final double beamIndex;
  final int itemCount;
  final double dustPhase;
  final bool isDark;
  final bool reducedMotion;

  const _ProjectorBeamPainter({
    required this.beamIndex,
    required this.itemCount,
    required this.dustPhase,
    required this.isDark,
    required this.reducedMotion,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (itemCount <= 0) return;
    final slotWidth = size.width / itemCount;
    final centerX = slotWidth * (beamIndex + 0.5);

    // 1. Cono exterior volumétrico del proyector
    const topHalfWidth = 14.0;
    final bottomHalfWidth = math.min(slotWidth * 0.54, 54.0);

    final outerCone = Path()
      ..moveTo(centerX - topHalfWidth, 0)
      ..lineTo(centerX + topHalfWidth, 0)
      ..lineTo(centerX + bottomHalfWidth, size.height)
      ..lineTo(centerX - bottomHalfWidth, size.height)
      ..close();

    final outerBeamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0.0, 0.35, 0.8, 1.0],
        colors: isDark
            ? [
                const Color(0x66FF7484),
                const Color(0x36F2384F),
                const Color(0x12F2384F),
                Colors.transparent,
              ]
            : [
                const Color(0x47E22D46),
                const Color(0x24F2384F),
                const Color(0x0AF2384F),
                Colors.transparent,
              ],
      ).createShader(
        Rect.fromLTRB(
          centerX - bottomHalfWidth,
          0,
          centerX + bottomHalfWidth,
          size.height,
        ),
      );
    canvas.drawPath(outerCone, outerBeamPaint);

    // 2. Núcleo cálido interior del haz (luz directa de la lámpara del proyector)
    const innerTopHalf = 7.0;
    final innerBottomHalf = bottomHalfWidth * 0.55;
    final innerCone = Path()
      ..moveTo(centerX - innerTopHalf, 0)
      ..lineTo(centerX + innerTopHalf, 0)
      ..lineTo(centerX + innerBottomHalf, size.height * 0.88)
      ..lineTo(centerX - innerBottomHalf, size.height * 0.88)
      ..close();

    final innerBeamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [
                const Color(0x78FFF0F2),
                const Color(0x28FF8A98),
                Colors.transparent,
              ]
            : [
                const Color(0x44FF5A6E),
                const Color(0x18F2384F),
                Colors.transparent,
              ],
      ).createShader(
        Rect.fromLTRB(
          centerX - innerBottomHalf,
          0,
          centerX + innerBottomHalf,
          size.height * 0.88,
        ),
      );
    canvas.drawPath(innerCone, innerBeamPaint);

    // 3. Ranura/lente luminosa superior del proyector
    final lensRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(centerX, 1.8), width: 32, height: 3.4),
      const Radius.circular(3),
    );
    canvas.drawRRect(
      lensRect,
      Paint()
        ..color = isDark ? const Color(0xFFFFDFE3) : AppColors.accent
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawRRect(
      lensRect,
      Paint()..color = isDark ? Colors.white : AppColors.lightAccent,
    );

    // 4. Motas de polvo flotando dentro del haz de luz del proyector
    if (!reducedMotion && isDark) {
      const seeds = [
        (0.18, 0.28, 1.3),
        (-0.24, 0.48, 1.0),
        (0.32, 0.62, 1.15),
        (-0.12, 0.74, 0.9),
        (0.08, 0.42, 1.2),
      ];
      for (var i = 0; i < seeds.length; i++) {
        final (xFactor, baseY, radius) = seeds[i];
        final y = ((baseY + dustPhase * (0.45 + i * 0.08)) % 0.82) * size.height + 6;
        final progressY = y / size.height;
        final spread = topHalfWidth + (bottomHalfWidth - topHalfWidth) * progressY;
        final driftX = math.sin((dustPhase * math.pi * 2) + i * 1.4) * 4.0;
        final x = centerX + (xFactor * spread) + driftX;
        final twinkle =
            0.35 + 0.65 * (0.5 + 0.5 * math.sin((dustPhase * math.pi * 4) + i * 2.1));
        final alpha = (1.0 - progressY) * 0.65 * twinkle;
        canvas.drawCircle(
          Offset(x, y),
          radius,
          Paint()..color = const Color(0xFFFFD8DE).withValues(alpha: alpha),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ProjectorBeamPainter oldDelegate) =>
      oldDelegate.beamIndex != beamIndex ||
      oldDelegate.dustPhase != dustPhase ||
      oldDelegate.isDark != isDark ||
      oldDelegate.reducedMotion != reducedMotion;
}

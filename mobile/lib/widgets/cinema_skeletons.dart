import 'package:material_ui/material_ui.dart';
import '../core/motion/cinema_motion.dart';
import '../core/theme/app_theme.dart';

/// Barrido diagonal de luz de proyector para placeholders y skeletons.
class CinemaShimmer extends StatefulWidget {
  final Widget child;

  const CinemaShimmer({super.key, required this.child});

  @override
  State<CinemaShimmer> createState() => _CinemaShimmerState();
}

class _CinemaShimmerState extends State<CinemaShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (CinemaMotion.reducedMotion(context)) {
      _controller.stop();
      _controller.value = 0.5;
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
    if (CinemaMotion.reducedMotion(context)) {
      return widget.child;
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? const Color(0xFF1A1922) : const Color(0xFFE4E2EA);
    final highlightColor =
        isDark ? const Color(0xFF33262F) : const Color(0xFFF9F7FC);

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final slide = -1.2 + (_controller.value * 2.4);
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(slide - 0.8, -0.35),
              end: Alignment(slide + 0.8, 0.35),
              colors: [baseColor, highlightColor, baseColor],
              stops: const [0.15, 0.5, 0.85],
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const _SkeletonBox({this.width, required this.height, this.radius = 6});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1922) : const Color(0xFFE4E2EA),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Skeleton proporcional al HeroBanner principal.
class HeroBannerSkeleton extends StatelessWidget {
  const HeroBannerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      child: Container(
        height: 410,
        width: double.infinity,
        color: isDark ? const Color(0xFF131219) : const Color(0xFFEAE8F0),
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: CinemaShimmer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const _SkeletonBox(width: 150, height: 10, radius: 3),
              const SizedBox(height: 12),
              const _SkeletonBox(width: 240, height: 30, radius: 5),
              const SizedBox(height: 8),
              const _SkeletonBox(width: 170, height: 30, radius: 5),
              const SizedBox(height: 14),
              const Row(
                children: [
                  _SkeletonBox(width: 82, height: 14, radius: 3),
                  SizedBox(width: 12),
                  _SkeletonBox(width: 44, height: 14, radius: 3),
                  SizedBox(width: 12),
                  _SkeletonBox(width: 40, height: 14, radius: 3),
                ],
              ),
              const SizedBox(height: 14),
              const _SkeletonBox(width: double.infinity, height: 12, radius: 3),
              const SizedBox(height: 6),
              const _SkeletonBox(width: 230, height: 12, radius: 3),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 136,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const _SkeletonBox(width: 140, height: 42, radius: 4),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Skeleton proporcional a una fila horizontal de pósteres.
class PosterRowSkeleton extends StatelessWidget {
  final int count;

  const PosterRowSkeleton({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 215,
      child: CinemaShimmer(
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: count,
          separatorBuilder: (_, _) => const SizedBox(width: 11),
          itemBuilder: (_, _) => const SizedBox(
            width: 138,
            child: AspectRatio(
              aspectRatio: 2 / 3,
              child: _SkeletonBox(height: 207, radius: 6),
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton en cuadrícula de 2 columnas para géneros, búsqueda y cartelera.
class PosterGridSkeleton extends StatelessWidget {
  final int count;
  final bool shrinkWrap;
  final double childAspectRatio;

  const PosterGridSkeleton({
    super.key,
    this.count = 6,
    this.shrinkWrap = false,
    this.childAspectRatio = 2 / 3,
  });

  @override
  Widget build(BuildContext context) {
    return CinemaShimmer(
      child: GridView.builder(
        padding: shrinkWrap ? EdgeInsets.zero : const EdgeInsets.all(16),
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap
            ? const NeverScrollableScrollPhysics()
            : const BouncingScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: childAspectRatio,
          crossAxisSpacing: 12,
          mainAxisSpacing: 14,
        ),
        itemCount: count,
        itemBuilder: (_, _) => const _SkeletonBox(height: 220, radius: 8),
      ),
    );
  }
}

/// Skeleton de filas de episodios al cambiar de temporada en series.
class EpisodeListSkeleton extends StatelessWidget {
  final int count;

  const EpisodeListSkeleton({super.key, this.count = 3});

  @override
  Widget build(BuildContext context) {
    return CinemaShimmer(
      child: Column(
        children: List.generate(
          count,
          (_) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Row(
                children: [
                  _SkeletonBox(width: 24, height: 18, radius: 3),
                  SizedBox(width: 10),
                  _SkeletonBox(width: 96, height: 58, radius: 4),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SkeletonBox(width: 130, height: 13, radius: 3),
                        SizedBox(height: 7),
                        _SkeletonBox(width: 85, height: 10, radius: 3),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton horizontal de chips de género mientras carga la lista por primera vez.
class GenreChipRowSkeleton extends StatelessWidget {
  const GenreChipRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return CinemaShimmer(
      child: Row(
        children: const [
          _SkeletonBox(width: 68, height: 30, radius: 18),
          SizedBox(width: 8),
          _SkeletonBox(width: 82, height: 30, radius: 18),
          SizedBox(width: 8),
          _SkeletonBox(width: 74, height: 30, radius: 18),
          SizedBox(width: 8),
          _SkeletonBox(width: 90, height: 30, radius: 18),
        ],
      ),
    );
  }
}

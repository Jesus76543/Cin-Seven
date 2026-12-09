import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../core/config/app_config.dart';
import '../core/motion/cinema_motion.dart';
import '../core/theme/app_theme.dart';
import '../models/media_item.dart';

class HeroBanner extends StatefulWidget {
  final MediaItem? featured;
  final String catalogMode;
  final VoidCallback? onMoreInfo;
  final VoidCallback? onExplore;
  final ValueNotifier<double>? scrollOffsetNotifier;

  const HeroBanner({
    super.key,
    required this.featured,
    required this.catalogMode,
    this.onMoreInfo,
    this.onExplore,
    this.scrollOffsetNotifier,
  });

  @override
  State<HeroBanner> createState() => _HeroBannerState();
}

class _HeroBannerState extends State<HeroBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _kenBurnsController;

  @override
  void initState() {
    super.initState();
    _kenBurnsController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (CinemaMotion.reducedMotion(context)) {
      _kenBurnsController.stop();
      _kenBurnsController.value = 0;
    } else if (!_kenBurnsController.isAnimating) {
      _kenBurnsController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _kenBurnsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTv = widget.catalogMode == 'tv';
    final featured = widget.featured;
    final title = featured?.displayTitle.isNotEmpty == true
        ? featured!.displayTitle
        : (isTv ? 'Historias para seguir.' : 'Historias que te mueven.');
    final score = featured?.voteAverage != null
        ? featured!.voteAverage!.toStringAsFixed(1)
        : '—';
    final year = featured?.year ?? 'Novedades';
    final description = (featured?.overview?.isNotEmpty == true)
        ? featured!.overview!
        : (isTv
            ? 'Explora nuevas series, encuentra historias que te atrapen y descubre qué ver episodio tras episodio.'
            : 'Explora películas populares, descubre nuevos estrenos y encuentra tu próxima historia favorita.');
    final backdropUrl = AppConfig.tmdbImageUrl(
      featured?.backdropPath,
      size: 'w1280',
    );
    final heroKey = ValueKey('${widget.catalogMode}-${featured?.id ?? 0}');

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      child: SizedBox(
        height: 410,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Fondo con sutil respiración cinematográfica tipo Ken Burns + parallax al hacer scroll
            AnimatedBuilder(
              animation: Listenable.merge([
                _kenBurnsController,
                ?widget.scrollOffsetNotifier,
              ]),
              builder: (_, child) {
                final t = Curves.easeInOutSine.transform(
                  _kenBurnsController.value,
                );
                final scrollY =
                    (widget.scrollOffsetNotifier?.value ?? 0).clamp(0.0, 420.0);
                final parallaxY = CinemaMotion.reducedMotion(context)
                    ? 0.0
                    : scrollY * 0.24;
                final fadeOut = CinemaMotion.reducedMotion(context)
                    ? 1.0
                    : (1.0 - (scrollY / 580.0)).clamp(0.35, 1.0);
                return Opacity(
                  opacity: fadeOut,
                  child: Transform.translate(
                    offset: Offset(0, parallaxY),
                    child: Transform.scale(
                      scale: 1.0 + t * 0.065,
                      alignment: Alignment(0.1 - t * 0.2, -0.35 + t * 0.12),
                      child: child,
                    ),
                  ),
                );
              },
              child: AnimatedSwitcher(
                duration: CinemaMotion.cinematic,
                child: backdropUrl.isNotEmpty
                    ? CachedNetworkImage(
                        key: ValueKey(backdropUrl),
                        imageUrl: backdropUrl,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        alignment: const Alignment(0, -0.35),
                        placeholder: (_, _) =>
                            Container(color: const Color(0xFF14131A)),
                        errorWidget: (_, _, _) =>
                            Container(color: const Color(0xFF14131A)),
                      )
                    : Container(
                        key: const ValueKey('fallback-hero'),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF211219), Color(0xFF09090B)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                        ),
                      ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  stops: [0.0, 0.45, 1.0],
                  colors: [
                    Color(0xEE09090B),
                    Color(0xB809090B),
                    Color(0x3809090B),
                  ],
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  stops: [0.0, 0.55, 1.0],
                  colors: [
                    Color(0xF509090B),
                    Color(0x4009090B),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  CinemaReveal(
                    key: ValueKey('overline-$heroKey'),
                    delay: Duration.zero,
                    slideOffset: Offset.zero,
                    startScale: 1.0,
                    child: Text(
                      isTv
                          ? 'SERIE DESTACADA DE LA SEMANA'
                          : 'DESTACADA DE LA SEMANA',
                      style: const TextStyle(
                        color: Color(0xFFAAA9AD),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  CinemaReveal(
                    key: ValueKey('title-$heroKey'),
                    delay: const Duration(milliseconds: 20),
                    duration: const Duration(milliseconds: 420),
                    slideOffset: const Offset(0, 0.08),
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            color: Colors.white,
                            fontSize: 34,
                            height: 1.02,
                            letterSpacing: -1.4,
                          ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  CinemaReveal(
                    key: ValueKey('meta-$heroKey'),
                    delay: const Duration(milliseconds: 75),
                    slideOffset: const Offset(0, 0.05),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '★ $score puntuación',
                              style: const TextStyle(
                                color: AppColors.accent,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              year,
                              style: const TextStyle(
                                color: Color(0xFFDAD9D8),
                                fontSize: 12,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: const Color(0xFF959598),
                                ),
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: const Text(
                                'TMDB',
                                style: TextStyle(
                                  color: Color(0xFFDAD9D8),
                                  fontSize: 9,
                                  letterSpacing: 0.7,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          description,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFD3D1D2),
                            fontSize: 13,
                            height: 1.55,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  CinemaReveal(
                    key: ValueKey('cta-$heroKey'),
                    delay: const Duration(milliseconds: 125),
                    slideOffset: const Offset(0, 0.04),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        CinemaPressable(
                          onTap: featured != null ? widget.onMoreInfo : null,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: featured != null
                                  ? AppColors.accent
                                  : AppColors.accent.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(4),
                              boxShadow: featured != null
                                  ? [
                                      BoxShadow(
                                        color: AppColors.accent
                                            .withValues(alpha: 0.35),
                                        blurRadius: 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 17,
                                  color: Color(0xFF111111),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Más información',
                                  style: TextStyle(
                                    color: Color(0xFF111111),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        CinemaPressable(
                          onTap: widget.onExplore,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.arrow_downward,
                                  size: 17,
                                  color: Color(0xFFF2F1F0),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  isTv
                                      ? 'Explorar series'
                                      : 'Explorar catálogo',
                                  style: const TextStyle(
                                    color: Color(0xFFF2F1F0),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const PulsingBeaconDot(size: 6),
                      const SizedBox(width: 7),
                      Text(
                        'CIN SEVEN · ${isTv ? 'SERIES' : 'CINE · PELÍCULAS'}',
                        style: const TextStyle(
                          color: Color(0xFFD1CFD2),
                          fontSize: 9,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

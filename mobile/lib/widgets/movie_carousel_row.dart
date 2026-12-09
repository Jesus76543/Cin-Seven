import 'package:material_ui/material_ui.dart';
import '../core/motion/cinema_motion.dart';
import '../models/media_item.dart';
import 'cinema_skeletons.dart';
import 'movie_poster_card.dart';

class MovieCarouselRow extends StatefulWidget {
  final String title;
  final String heroTagPrefix;
  final List<MediaItem> movies;
  final bool loading;
  final String error;
  final Set<int> favoriteIds;
  final void Function(MediaItem item, String heroTag) onSelect;
  final void Function(MediaItem item) onToggleFavorite;

  const MovieCarouselRow({
    super.key,
    required this.title,
    required this.heroTagPrefix,
    required this.movies,
    required this.loading,
    required this.error,
    required this.favoriteIds,
    required this.onSelect,
    required this.onToggleFavorite,
  });

  @override
  State<MovieCarouselRow> createState() => _MovieCarouselRowState();
}

class _MovieCarouselRowState extends State<MovieCarouselRow> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const itemExtent = 149.0; // 138 width + 11 spacing
    final reduce = CinemaMotion.reducedMotion(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            widget.title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        const SizedBox(height: 12),
        if (widget.error.isNotEmpty && widget.movies.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              widget.error,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
              ),
            ),
          )
        else if (widget.loading && widget.movies.isEmpty)
          const PosterRowSkeleton()
        else
          SizedBox(
            height: 215,
            child: ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: widget.movies.length,
              separatorBuilder: (_, _) => const SizedBox(width: 11),
              itemBuilder: (context, index) {
                final item = widget.movies[index];
                final tag = '${widget.heroTagPrefix}-${item.id}';
                Widget card = MoviePosterCard(
                  movie: item,
                  width: 138,
                  heroTag: tag,
                  isFavorite: widget.favoriteIds.contains(item.id),
                  onTap: () => widget.onSelect(item, tag),
                  onToggleFavorite: () => widget.onToggleFavorite(item),
                );

                // Profundidad 3D sutil reactiva al desplazamiento horizontal
                if (!reduce) {
                  card = AnimatedBuilder(
                    animation: _scrollController,
                    child: card,
                    builder: (context, child) {
                      final offset = _scrollController.hasClients
                          ? _scrollController.offset
                          : 0.0;
                      final itemCenter = (index * itemExtent) + 69.0;
                      final viewportCenter = offset + 180.0;
                      final delta =
                          ((itemCenter - viewportCenter) / 360.0).clamp(-1.0, 1.0);
                      final scale = 1.0 - (delta.abs() * 0.045);
                      final matrix = Matrix4.identity()
                        ..setEntry(3, 2, 0.001)
                        ..rotateY(delta * -0.075)
                        ..scaleByDouble(scale, scale, 1.0, 1.0);
                      return Transform(
                        alignment: Alignment.center,
                        transform: matrix,
                        child: child,
                      );
                    },
                  );
                }

                if (index < 6) {
                  return CinemaReveal(
                    key: ValueKey('reveal-$tag'),
                    delay: CinemaMotion.organicStagger(index),
                    slideOffset: const Offset(0, 0.06),
                    child: card,
                  );
                }
                return card;
              },
            ),
          ),
      ],
    );
  }
}

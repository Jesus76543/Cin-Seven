import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../core/config/app_config.dart';
import '../core/motion/cinema_motion.dart';
import '../core/theme/app_theme.dart';
import '../models/media_item.dart';
import 'cinema_skeletons.dart';

class MoviePosterCard extends StatelessWidget {
  final MediaItem movie;
  final VoidCallback onTap;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final double? width;
  final String? heroTag;

  const MoviePosterCard({
    super.key,
    required this.movie,
    required this.onTap,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.width,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final posterUrl = AppConfig.tmdbImageUrl(movie.posterPath);
    final rating = movie.voteAverage != null
        ? movie.voteAverage!.toStringAsFixed(1)
        : '—';

    Widget posterImage = posterUrl.isNotEmpty
        ? CachedNetworkImage(
            imageUrl: posterUrl,
            fit: BoxFit.cover,
            fadeInDuration: const Duration(milliseconds: 240),
            placeholder: (_, _) => CinemaShimmer(
              child: Container(color: const Color(0xFF1E1D24)),
            ),
            errorWidget: (_, _, _) => Container(
              color: const Color(0xFF1B1B1E),
              child: const Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: Colors.white24,
                ),
              ),
            ),
          )
        : Container(
            color: const Color(0xFF1B1B1E),
            padding: const EdgeInsets.all(10),
            child: Center(
              child: Text(
                movie.displayTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );

    if (heroTag != null) {
      posterImage = Hero(tag: heroTag!, child: posterImage);
    }

    return SizedBox(
      width: width,
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: CinemaPressable(
          onTap: onTap,
          pressedScale: 0.96,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              color: const Color(0xFF1B1B1E),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  posterImage,
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(10, 34, 10, 10),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Color(0xF0000000), Colors.transparent],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            movie.displayTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                movie.year,
                                style: const TextStyle(
                                  color: Color(0xFFC3C1C3),
                                  fontSize: 10,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                '★ $rating',
                                style: const TextStyle(
                                  color: AppColors.accent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (movie.mediaType == 'movie' && onToggleFavorite != null)
                    Positioned(
                      top: 3,
                      right: 3,
                      child: FavoriteHeartButton(
                        isFavorite: isFavorite,
                        onTap: onToggleFavorite!,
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

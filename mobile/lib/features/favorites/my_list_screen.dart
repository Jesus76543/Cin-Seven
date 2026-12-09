import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_state.dart';
import '../../widgets/movie_poster_card.dart';
import '../auth/auth_sheet.dart';
import '../details/media_detail_screen.dart';

class MyListScreen extends StatelessWidget {
  const MyListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.authUser;
    final favorites = appState.favoriteMovies;

    if (user == null) {
      return Center(
        child: CinemaReveal(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingIcon(
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.accent.withValues(alpha: 0.12),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.45),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.22),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.favorite_outline,
                      color: AppColors.accent,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'TU ESPACIO EN CIN SEVEN',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.accent,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Guarda tus películas favoritas',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Inicia sesión para sincronizar Mi lista con tu cuenta y encontrarla en la web o en tu teléfono.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                CinemaPressable(
                  onTap: () => showAuthSheet(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(5),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Text(
                      'Iniciar sesión o crear cuenta',
                      style: TextStyle(
                        color: Color(0xFF111111),
                        fontWeight: FontWeight.w700,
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

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: appState.loadFavorites,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TU CUENTA',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Mi lista',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  if (appState.favoriteError.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      appState.favoriteError,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (favorites.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(
                    'Todavía no guardaste películas. Usa el corazón en cualquier título para añadirlo aquí.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                        ),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 2 / 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 14,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final movie = favorites[index];
                    final tag = 'fav-${movie.id}';
                    final card = MoviePosterCard(
                      movie: movie,
                      heroTag: tag,
                      isFavorite: true,
                      onTap: () => Navigator.of(context).push(
                        CinemaPageRoute(
                          builder: (_) => MediaDetailScreen(
                            item: movie,
                            heroTag: tag,
                          ),
                        ),
                      ),
                      onToggleFavorite: () => appState.toggleFavorite(
                        movie,
                        onRequireLogin: () => showAuthSheet(context),
                      ),
                    );
                    if (index < 6) {
                      return CinemaReveal(
                        delay: CinemaMotion.organicStagger(index),
                        child: card,
                      );
                    }
                    return card;
                  },
                  childCount: favorites.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

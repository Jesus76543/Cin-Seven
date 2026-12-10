import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/config/app_config.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../models/media_item.dart';
import '../../services/cinema_features_service.dart';
import '../../state/app_state.dart';
import '../../widgets/cinema_skeletons.dart';
import '../../widgets/hero_banner.dart';
import '../../widgets/movie_carousel_row.dart';
import '../../widgets/movie_poster_card.dart';
import '../auth/auth_sheet.dart';
import '../details/media_detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _scrollController = ScrollController();
  final _scrollOffset = ValueNotifier<double>(0);
  final _catalogKey = GlobalKey();
  List<MediaItem> _managedMovies = [];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadManagedMovies();
  }

  Future<void> _loadManagedMovies() async {
    try {
      final rows = await CinemaFeaturesService(context.read<AppState>().apiClient).fetchManagedMovies();
      if (!mounted) return;
      setState(() {
        _managedMovies = rows.map((row) => MediaItem.fromJson({
          'id': row['tmdbId'] ?? row['tmdb_id'],
          'media_type': row['mediaType'] ?? row['media_type'] ?? 'movie',
          'title': row['title'],
          'name': row['title'],
          'poster_path': row['posterPath'] ?? row['poster_path'],
          'release_date': row['releaseDate'] ?? row['release_date'],
        }, mediaType: '${row['mediaType'] ?? row['media_type'] ?? 'movie'}')).toList();
      });
    } catch (_) {
      // El catálogo principal continúa disponible aunque aún no haya selección local.
    }
  }

  Future<void> _refreshCatalog() async {
    final appState = context.read<AppState>();
    await Future.wait<void>([appState.loadCatalog(), _loadManagedMovies()]);
  }

  void _onScroll() {
    _scrollOffset.value = _scrollController.offset;
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _scrollOffset.dispose();
    super.dispose();
  }

  void _openDetail(MediaItem item, {String? heroTag}) {
    Navigator.of(context).push(
      CinemaPageRoute(
        builder: (_) => MediaDetailScreen(item: item, heroTag: heroTag),
      ),
    );
  }

  void _scrollToCatalog() {
    final targetContext = _catalogKey.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 500),
        curve: CinemaMotion.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = appState.isDark;
    final isTv = appState.catalogMode == 'tv';
    final categories = isTv ? tvCategories : movieCategories;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.1)
        : AppColors.lightBorder;
    final toolbarBg =
        isDark ? const Color(0xFF0D0E13) : const Color(0xF5FAF9FC);

    final selectedTvCat = appState.selectedTvCategory;
    final tvFilteredItems = selectedTvCat != null
        ? appState.itemsForCategory(selectedTvCat.path)
        : const <MediaItem>[];

    return Column(
      children: [
        // Selector principal siempre fijo y estable (Películas | Series) + riel de categorías dedicado
        Container(
          decoration: BoxDecoration(
            color: toolbarBg,
            border: Border(bottom: BorderSide(color: borderColor)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                child: CinemaSegmentedToggle(
                  leftLabel: 'Películas',
                  rightLabel: 'Series',
                  leftIcon: Icons.movie_outlined,
                  rightIcon: Icons.tv_outlined,
                  isRightSelected: isTv,
                  onChanged: (tvSelected) =>
                      appState.setCatalogMode(tvSelected ? 'tv' : 'movie'),
                ),
              ),
              SizedBox(
                height: 44,
                child: AnimatedSwitcher(
                  duration: CinemaMotion.fast,
                  switchInCurve: CinemaMotion.easeOut,
                  child: isTv
                      ? ListView(
                          key: const ValueKey('tv-categories-rail'),
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
                          children: [
                            _CategoryChip(
                              label: 'Todas',
                              selected: selectedTvCat == null,
                              onTap: () => appState.selectTvCategory(null),
                            ),
                            ...tvCategories.map(
                              (cat) => Padding(
                                padding: const EdgeInsets.only(left: 7),
                                child: _CategoryChip(
                                  label: cat.title,
                                  selected: selectedTvCat?.path == cat.path,
                                  onTap: () => appState.selectTvCategory(cat),
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView(
                          key: const ValueKey('movie-genres-rail'),
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
                          children: [
                            _CategoryChip(
                              label: 'Para ti',
                              selected: appState.selectedGenre == null,
                              onTap: () => appState.selectGenre(null),
                            ),
                            if (appState.movieGenres.isEmpty &&
                                appState.catalogLoading)
                              const Padding(
                                padding: EdgeInsets.only(left: 8),
                                child: GenreChipRowSkeleton(),
                              )
                            else
                              ...appState.movieGenres.map(
                                (genre) => Padding(
                                  padding: const EdgeInsets.only(left: 7),
                                  child: _CategoryChip(
                                    label: genre.name,
                                    selected:
                                        appState.selectedGenre?.id == genre.id,
                                    onTap: () => appState.selectGenre(genre),
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),

        // Contenido principal con scroll parallax
        Expanded(
          child: RefreshIndicator(
            color: AppColors.accent,
            onRefresh: _refreshCatalog,
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  sliver: SliverToBoxAdapter(
                    child: AnimatedSwitcher(
                      duration: CinemaMotion.medium,
                      child: (appState.catalogLoading &&
                              appState.currentHero == null)
                          ? const HeroBannerSkeleton(key: ValueKey('hero-skel'))
                          : HeroBanner(
                              key: ValueKey('hero-${appState.catalogMode}'),
                              featured: appState.currentHero,
                              catalogMode: appState.catalogMode,
                              scrollOffsetNotifier: _scrollOffset,
                              onMoreInfo: appState.currentHero != null
                                  ? () => _openDetail(appState.currentHero!)
                                  : null,
                              onExplore: _scrollToCatalog,
                            ),
                    ),
                  ),
                ),
                if (appState.trendingSidebar.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const PulsingBeaconDot(size: 6),
                              const SizedBox(width: 8),
                              Text(
                                'NUEVO EN CIN SEVEN',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 68,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: appState.trendingSidebar.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (context, index) {
                                final item = appState.trendingSidebar[index];
                                final thumbUrl = AppConfig.tmdbImageUrl(
                                  item.backdropPath ?? item.posterPath,
                                  size: 'w300',
                                );
                                return CinemaReveal(
                                  delay: CinemaMotion.organicStagger(index),
                                  child: CinemaPressable(
                                    onTap: () => _openDetail(item),
                                    pressedScale: 0.96,
                                    child: Container(
                                      width: 220,
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? Colors.white
                                                .withValues(alpha: 0.05)
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: borderColor),
                                      ),
                                      child: Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(5),
                                            child: thumbUrl.isNotEmpty
                                                ? CachedNetworkImage(
                                                    imageUrl: thumbUrl,
                                                    width: 66,
                                                    height: 52,
                                                    fit: BoxFit.cover,
                                                  )
                                                : Container(
                                                    width: 66,
                                                    height: 52,
                                                    color:
                                                        const Color(0xFF24242A),
                                                  ),
                                          ),
                if (_managedMovies.any((item) => item.isTv == isTv))
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 22),
                      child: MovieCarouselRow(
                        title: isTv ? 'SERIES SELECCIONADAS POR CIN SEVEN' : 'SELECCIÓN CIN SEVEN',
                        heroTagPrefix: 'managed-${appState.catalogMode}',
                        movies: _managedMovies.where((item) => item.isTv == isTv).toList(),
                        loading: false,
                        error: '',
                        favoriteIds: appState.favoriteIds,
                        onSelect: (item, tag) => _openDetail(item, heroTag: tag),
                        onToggleFavorite: (item) => appState.toggleFavorite(
                          item,
                          onRequireLogin: () => showAuthSheet(context),
                        ),
                      ),
                    ),
                  ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  item.displayTitle,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  '★ ${item.voteAverage?.toStringAsFixed(1) ?? '—'} · ${item.year}',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(fontSize: 10),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(
                                            Icons.play_arrow_rounded,
                                            size: 18,
                                            color: AppColors.accent,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Vista filtrada por género (Películas)
                if (!isTv && appState.selectedGenre != null) ...[
                  SliverToBoxAdapter(
                    key: _catalogKey,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 26, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'EXPLORAR POR GÉNERO',
                            style: TextStyle(
                              color: AppColors.accent,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.8,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            appState.selectedGenre!.name,
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Películas populares de este género.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (appState.genreError.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          appState.genreError,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    )
                  else if (appState.genreLoading)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16, 4, 16, 28),
                        child: PosterGridSkeleton(count: 6, shrinkWrap: true),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 2 / 3,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 14,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final movie = appState.genreMovies[index];
                            final tag =
                                'genre-${appState.selectedGenre!.id}-${movie.id}';
                            final card = MoviePosterCard(
                              movie: movie,
                              heroTag: tag,
                              isFavorite:
                                  appState.favoriteIds.contains(movie.id),
                              onTap: () => _openDetail(movie, heroTag: tag),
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
                          childCount: appState.genreMovies.length,
                        ),
                      ),
                    ),
                ]
                // Vista filtrada por categoría (Series)
                else if (isTv && selectedTvCat != null) ...[
                  SliverToBoxAdapter(
                    key: _catalogKey,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 26, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'SERIES · CATEGORÍA',
                            style: TextStyle(
                              color: AppColors.accent,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.8,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            selectedTvCat.title,
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Temporadas y episodios seleccionados para maratonear.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (appState.catalogLoading && tvFilteredItems.isEmpty)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16, 4, 16, 28),
                        child: PosterGridSkeleton(count: 6, shrinkWrap: true),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 2 / 3,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 14,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final series = tvFilteredItems[index];
                            final tag =
                                'tvcat-${selectedTvCat.path}-${series.id}';
                            final card = MoviePosterCard(
                              movie: series,
                              heroTag: tag,
                              onTap: () => _openDetail(series, heroTag: tag),
                            );
                            if (index < 6) {
                              return CinemaReveal(
                                delay: CinemaMotion.organicStagger(index),
                                child: card,
                              );
                            }
                            return card;
                          },
                          childCount: tvFilteredItems.length,
                        ),
                      ),
                    ),
                ]
                // Vista editorial completa con los 4 carruseles
                else ...[
                  SliverToBoxAdapter(
                    key: _catalogKey,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 28, 16, 20),
                      child: Container(
                        padding: const EdgeInsets.only(bottom: 18),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: borderColor)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isTv
                                  ? 'UNIVERSO DE SERIES'
                                  : 'SELECCIÓN EDITORIAL',
                              style: const TextStyle(
                                color: AppColors.accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text.rich(
                              TextSpan(
                                text: isTv
                                    ? 'Una historia\n'
                                    : 'Tu próxima película\n',
                                children: [
                                  TextSpan(
                                    text: isTv ? 'por episodio.' : 'está aquí.',
                                    style: TextStyle(
                                      color: isDark
                                          ? const Color(0xFF85848A)
                                          : const Color(0xFF777780),
                                    ),
                                  ),
                                ],
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineLarge
                                  ?.copyWith(fontSize: 30, height: 1.05),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              isTv
                                  ? 'Series para descubrir, temporadas para maratonear y episodios que querrás ver uno tras otro.'
                                  : 'Una selección que se renueva. Explora los títulos que están dando de qué hablar, clásicos imprescindibles y lo que viene en camino.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontSize: 12, height: 1.55),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (appState.catalogError.isNotEmpty &&
                      appState.itemsForCategory(categories.first.path).isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .error
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Theme.of(context)
                                  .colorScheme
                                  .error
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appState.catalogError,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 10),
                              CinemaPressable(
                                onTap: appState.loadCatalog,
                                child: OutlinedButton.icon(
                                  onPressed: appState.loadCatalog,
                                  icon: const Icon(Icons.refresh, size: 16),
                                  label: const Text('Reintentar conexión'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final cat = categories[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: MovieCarouselRow(
                            title: cat.title,
                            heroTagPrefix: 'row-${cat.path}',
                            movies: appState.itemsForCategory(cat.path),
                            loading: appState.catalogLoading,
                            error: appState.errorForCategory(cat.path),
                            favoriteIds: appState.favoriteIds,
                            onSelect: (item, tag) =>
                                _openDetail(item, heroTag: tag),
                            onToggleFavorite: (item) => appState.toggleFavorite(
                              item,
                              onRequireLogin: () => showAuthSheet(context),
                            ),
                          ),
                        );
                      },
                      childCount: categories.length,
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return CinemaPressable(
      onTap: onTap,
      pressedScale: 0.93,
      child: AnimatedContainer(
        duration: CinemaMotion.fast,
        curve: CinemaMotion.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected
              ? AppColors.accent.withValues(alpha: 0.18)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.04)
                  : const Color(0x0A282432)),
          border: Border.all(
            color: selected
                ? AppColors.accent
                : (isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : const Color(0x29231E2A)),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? (isDark ? Colors.white : AppColors.lightAccent)
                : (isDark ? const Color(0xFFCBC9CD) : const Color(0xFF54535D)),
          ),
        ),
      ),
    );
  }
}

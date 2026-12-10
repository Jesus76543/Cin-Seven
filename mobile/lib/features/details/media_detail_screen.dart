import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/config/app_config.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/validation/form_validators.dart';
import '../../models/media_item.dart';
import '../../services/cinema_features_service.dart';
import '../../services/playback_service.dart';
import '../../state/app_state.dart';
import '../../widgets/cin_seven_logo.dart';
import '../../widgets/cinema_skeletons.dart';
import '../auth/auth_sheet.dart';
import '../player/media_player_screen.dart';

class MediaDetailScreen extends StatefulWidget {
  final MediaItem item;
  final String? heroTag;

  const MediaDetailScreen({super.key, required this.item, this.heroTag});

  @override
  State<MediaDetailScreen> createState() => _MediaDetailScreenState();
}

class _MediaDetailScreenState extends State<MediaDetailScreen>
    with SingleTickerProviderStateMixin {
  MediaItem? _details;
  String _detailError = '';
  bool _streamAvailable = false;

  int? _seasonNumber;
  SeasonDetails? _seasonDetails;
  bool _loadingSeason = false;

  late final AnimationController _ambientController;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );
    _loadDetails();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (CinemaMotion.reducedMotion(context)) {
      _ambientController.stop();
      _ambientController.value = 0.5;
    } else if (!_ambientController.isAnimating) {
      _ambientController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    super.dispose();
  }

  Future<void> _loadDetails() async {
    final appState = context.read<AppState>();
    try {
      final fetched = await appState.moviesService.getDetails(
        widget.item.id,
        mediaType: widget.item.mediaType,
      );
      if (!mounted) return;
      int? initialSeason;
      if (fetched.isTv && fetched.seasons.isNotEmpty) {
        final regular = fetched.seasons.where((s) => s.seasonNumber > 0);
        initialSeason = regular.isNotEmpty
            ? regular.first.seasonNumber
            : fetched.seasons.first.seasonNumber;
      }
      setState(() {
        _details = fetched;
        _detailError = '';
        _seasonNumber = initialSeason;
      });
      if (fetched.isTv && initialSeason != null) {
        _loadSeason(initialSeason);
      } else if (!fetched.isTv) {
        final available =
            await PlaybackService(appState.apiClient).isAvailable(fetched.id);
        if (mounted) setState(() => _streamAvailable = available);
      }
    } catch (err) {
      if (mounted) setState(() => _detailError = err.toString());
    }
  }

  Future<void> _loadSeason(int seasonNumber) async {
    setState(() {
      _seasonNumber = seasonNumber;
      _loadingSeason = true;
      _seasonDetails = null;
    });
    try {
      final season = await context
          .read<AppState>()
          .moviesService
          .getTvSeason(widget.item.id, seasonNumber);
      if (mounted) {
        setState(() {
          _seasonDetails = season;
          _loadingSeason = false;
        });
      }
    } catch (err) {
      if (mounted) {
        setState(() {
          _detailError = err.toString();
          _loadingSeason = false;
        });
      }
    }
  }

  void _openPlayer({EpisodeItem? episode, String? trailerKey}) {
    final film = _details ?? widget.item;
    final appState = context.read<AppState>();
    final useCloudflare =
        trailerKey == null && _streamAvailable && appState.authUser != null;

    Navigator.of(context).push(
      CinemaPageRoute(
        builder: (_) => MediaPlayerScreen(
          media: film,
          episode: episode,
          trailerKey: trailerKey,
          preferCloudflareStream: useCloudflare,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final film = _details ?? widget.item;
    final isTv = film.isTv;
    final accent = getFilmAccent(genres: film.genres, title: film.displayTitle);
    final backdropPath = film.backdropPath ?? widget.item.backdropPath;
    final backdropUrl = AppConfig.tmdbImageUrl(backdropPath, size: 'w1280');
    final posterUrl = AppConfig.tmdbImageUrl(film.posterPath);
    final trailer = film.youtubeTrailer;
    final director = film.primaryDirector;
    final cast = film.cast.take(5).toList();
    final stills = film.stills
        .where((s) => s.filePath != backdropPath)
        .take(6)
        .toList();
    final firstEpisode = _seasonDetails?.episodes.isNotEmpty == true
        ? _seasonDetails!.episodes.first
        : null;
    final isFavorite = !isTv && appState.favoriteIds.contains(film.id);
    final duration = film.displayDuration;
    final durationLabel = duration != null && duration > 0
        ? (isTv
            ? '$duration min por episodio'
            : '${duration ~/ 60} h ${duration % 60} min')
        : null;

    Widget? posterWidget;
    if (posterUrl.isNotEmpty) {
      Widget img = CachedNetworkImage(
        imageUrl: posterUrl,
        fit: BoxFit.cover,
      );
      if (widget.heroTag != null) {
        img = Hero(tag: widget.heroTag!, child: img);
      }
      posterWidget = Container(
        width: 96,
        height: 144,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.2),
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.28),
              blurRadius: 24,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: img,
        ),
      );
    }

    return Theme(
      data: AppTheme.dark(),
      child: Scaffold(
        backgroundColor: const Color(0xFF101116),
        body: Stack(
          children: [
            if (backdropUrl.isNotEmpty)
              Positioned.fill(
                child: Opacity(
                  opacity: 0.35,
                  child: CachedNetworkImage(
                    imageUrl: backdropUrl,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -0.35),
                  ),
                ),
              ),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _ambientController,
                builder: (_, _) {
                  final drift = _ambientController.value;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.55 + drift * 0.3, -0.35),
                        radius: 0.95 + drift * 0.12,
                        colors: [
                          accent.withValues(alpha: 0.20 + drift * 0.1),
                          const Color(0xF2101116),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  expandedHeight: 230,
                  backgroundColor: const Color(0xE6101116),
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  title: Row(
                    children: [
                      const CinSevenMark(size: 28),
                      const SizedBox(width: 10),
                      Text(
                        'FICHA DE ${isTv ? 'SERIE' : 'PELÍCULA'}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          color: Color(0xFFE4E2E3),
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    if (!isTv)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FavoriteHeartButton(
                          isFavorite: isFavorite,
                          activeColor: accent,
                          size: 34,
                          onTap: () => appState.toggleFavorite(
                            film,
                            onRequireLogin: () => showAuthSheet(context),
                          ),
                        ),
                      ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (backdropUrl.isNotEmpty)
                          CachedNetworkImage(
                            imageUrl: backdropUrl,
                            fit: BoxFit.cover,
                          ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x9907080C),
                                Color(0xF5101116),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          ?posterWidget,
                          Expanded(
                            child: CinemaReveal(
                              slideOffset: const Offset(0, 0.06),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    film.displayTitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .displaySmall
                                        ?.copyWith(
                                          color: Colors.white,
                                          fontSize: 30,
                                          height: 1.02,
                                          letterSpacing: -1.1,
                                        ),
                                  ),
                                  if (film.tagline?.isNotEmpty == true) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      '“${film.tagline}”',
                                      style: const TextStyle(
                                        color: Color(0xFFE9D7D9),
                                        fontSize: 13,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        children: [
                          Text(
                            film.year,
                            style: const TextStyle(
                              color: Color(0xFFE0DFE1),
                              fontSize: 12,
                            ),
                          ),
                          if (durationLabel != null)
                            Text(
                              durationLabel,
                              style: const TextStyle(
                                color: Color(0xFFE0DFE1),
                                fontSize: 12,
                              ),
                            ),
                          Text(
                            '★ ${film.voteAverage?.toStringAsFixed(1) ?? '—'}',
                            style: TextStyle(
                              color: accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (film.originalLanguage != null)
                            Text(
                              film.originalLanguage!.toUpperCase(),
                              style: const TextStyle(
                                color: Color(0xFFE0DFE1),
                                fontSize: 12,
                              ),
                            ),
                          if (isTv && film.numberOfSeasons != null)
                            Text(
                              '${film.numberOfSeasons} ${film.numberOfSeasons == 1 ? 'temporada' : 'temporadas'}',
                              style: const TextStyle(
                                color: Color(0xFFE0DFE1),
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                      if (film.genres.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: film.genres
                              .map(
                                (g) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.14),
                                    border: Border.all(
                                      color: accent.withValues(alpha: 0.55),
                                    ),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Text(
                                    g.name,
                                    style: const TextStyle(
                                      color: Color(0xFFEEEEEE),
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        film.overview?.isNotEmpty == true
                            ? film.overview!
                            : 'La sinopsis todavía no está disponible.',
                        style: const TextStyle(
                          color: Color(0xFFE0DFE2),
                          fontSize: 14,
                          height: 1.7,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          CinemaPressable(
                            onTap: isTv
                                ? (firstEpisode != null
                                    ? () => _openPlayer(episode: firstEpisode)
                                    : null)
                                : () => _openPlayer(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: (isTv && firstEpisode == null)
                                    ? accent.withValues(alpha: 0.4)
                                    : accent,
                                borderRadius: BorderRadius.circular(4),
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.38),
                                    blurRadius: 16,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.play_arrow,
                                    size: 19,
                                    color: Color(0xFF111111),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    isTv
                                        ? 'Ver primer episodio'
                                        : (_streamAvailable
                                            ? 'Reproducir película (HLS)'
                                            : 'Reproducir película'),
                                    style: const TextStyle(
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
                            onTap: trailer != null
                                ? () => _openPlayer(trailerKey: trailer.key)
                                : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(
                                  alpha: trailer != null ? 0.12 : 0.05,
                                ),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: Colors.white.withValues(
                                    alpha: trailer != null ? 0.28 : 0.1,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.play_circle_outline,
                                    size: 18,
                                    color: trailer != null
                                        ? Colors.white
                                        : Colors.white38,
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    trailer != null
                                        ? 'Ver tráiler'
                                        : 'Tráiler no disponible',
                                    style: TextStyle(
                                      color: trailer != null
                                          ? Colors.white
                                          : Colors.white38,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (director != null || cast.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.only(top: 16),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (director != null) ...[
                                Text(
                                  isTv ? 'CREADA POR' : 'DIRECCIÓN',
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  director.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                              if (cast.isNotEmpty) ...[
                                Text(
                                  'REPARTO',
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  cast.map((p) => p.name).join(' · '),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      _MovieReviewsSection(movieId: film.id, accent: accent),
                      if (isTv) ...[
                        const SizedBox(height: 26),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'EPISODIOS',
                              style: TextStyle(
                                color: accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                              ),
                            ),
                            if (film.seasons.isNotEmpty)
                              DropdownButton<int>(
                                value: _seasonNumber,
                                dropdownColor: const Color(0xFF18181C),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                                items: film.seasons
                                    .map(
                                      (s) => DropdownMenuItem<int>(
                                        value: s.seasonNumber,
                                        child: Text(s.name),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) _loadSeason(val);
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (_loadingSeason)
                          const EpisodeListSkeleton()
                        else if (_seasonDetails?.episodes.isNotEmpty == true)
                          ..._seasonDetails!.episodes.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final ep = entry.value;
                            final row = Padding(
                              padding: const EdgeInsets.only(bottom: 9),
                              child: CinemaPressable(
                                onTap: () => _openPlayer(episode: ep),
                                pressedScale: 0.97,
                                child: Container(
                                  padding: const EdgeInsets.all(9),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.12),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 26,
                                        child: Text(
                                          ep.episodeNumber
                                              .toString()
                                              .padLeft(2, '0'),
                                          style: TextStyle(
                                            color: accent,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: ep.stillPath != null
                                            ? CachedNetworkImage(
                                                imageUrl:
                                                    AppConfig.tmdbImageUrl(
                                                  ep.stillPath,
                                                  size: 'w300',
                                                ),
                                                width: 96,
                                                height: 58,
                                                fit: BoxFit.cover,
                                              )
                                            : Container(
                                                width: 96,
                                                height: 58,
                                                color: const Color(0xFF242329),
                                                child: Icon(
                                                  Icons.play_arrow,
                                                  color: accent,
                                                ),
                                              ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              ep.name.isNotEmpty
                                                  ? ep.name
                                                  : 'Episodio ${ep.episodeNumber}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '${ep.runtime != null ? '${ep.runtime} min · ' : ''}${ep.airDate ?? ''}',
                                              style: const TextStyle(
                                                color: Color(0xFFAAA9AD),
                                                fontSize: 10,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.play_arrow_rounded,
                                        color: accent,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                            if (idx < 6) {
                              return CinemaReveal(
                                delay: CinemaMotion.organicStagger(idx),
                                child: row,
                              );
                            }
                            return row;
                          })
                        else
                          const Text(
                            'Cargando episodios…',
                            style: TextStyle(color: Color(0xFFAAA9AD)),
                          ),
                      ],
                      if (stills.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'UN VISTAZO A LA HISTORIA',
                              style: TextStyle(
                                color: accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                              ),
                            ),
                            Text(
                              '${stills.length} FOTOGRAMAS',
                              style: const TextStyle(
                                color: Color(0xFFAAA9AD),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 108,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: stills.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (_, idx) => CinemaReveal(
                              delay: CinemaMotion.organicStagger(idx),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: CachedNetworkImage(
                                  imageUrl: AppConfig.tmdbImageUrl(
                                    stills[idx].filePath,
                                    size: 'w780',
                                  ),
                                  width: 185,
                                  height: 108,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (_detailError.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          _detailError,
                          style: const TextStyle(
                            color: Color(0xFFFFAAA0),
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 26),
                      Container(
                        padding: const EdgeInsets.only(top: 14),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: Colors.white.withValues(alpha: 0.13),
                            ),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text.rich(
                              TextSpan(
                                text: 'CIN ',
                                children: [
                                  TextSpan(
                                    text: 'SEVEN',
                                    style: TextStyle(
                                      color: AppColors.accent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              style: TextStyle(
                                color: Color(0xFFAAA9AD),
                                fontSize: 10,
                                letterSpacing: 1.3,
                              ),
                            ),
                            Text(
                              'DATOS E IMÁGENES · TMDB',
                              style: TextStyle(
                                color: Color(0xFFAAA9AD),
                                fontSize: 10,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MovieReviewsSection extends StatefulWidget {
  final int movieId;
  final Color accent;

  const _MovieReviewsSection({required this.movieId, required this.accent});

  @override
  State<_MovieReviewsSection> createState() => _MovieReviewsSectionState();
}

class _MovieReviewsSectionState extends State<_MovieReviewsSection> {
  final _formKey = GlobalKey<FormState>();
  final _commentCtrl = TextEditingController();
  int _rating = 5;
  List<MovieReviewItem> _reviews = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final service = CinemaFeaturesService(context.read<AppState>().apiClient);
    try {
      final list = await service.fetchReviews(widget.movieId);
      if (mounted) setState(() => _reviews = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final text = _commentCtrl.text.trim();
    final service = CinemaFeaturesService(context.read<AppState>().apiClient);
    try {
      await service.createReview(
        movieId: widget.movieId,
        rating: _rating,
        comment: text,
      );
      _commentCtrl.clear();
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.watch<AppState>().authUser != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'RESEÑAS DE LA COMUNIDAD',
          style: TextStyle(
            color: widget.accent,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 10),
        if (loggedIn) ...[
          Row(
            children: [
              for (int s = 1; s <= 5; s++)
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28),
                  icon: Icon(
                    s <= _rating ? Icons.star_rounded : Icons.star_border_rounded,
                    color: const Color(0xFFFFB74D),
                    size: 20,
                  ),
                  onPressed: () => setState(() => _rating = s),
                ),
            ],
          ),
          Form(
            key: _formKey,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _commentCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    validator: FormValidators.reviewComment,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      hintText: 'Escribe tu reseña (3–500 caracteres)…',
                      hintStyle: TextStyle(color: Colors.white54),
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(backgroundColor: widget.accent),
                  child: const Text('Enviar'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_loading)
          const LinearProgressIndicator()
        else if (_reviews.isEmpty)
          const Text(
            'Sé el primero en dejar una reseña.',
            style: TextStyle(color: Colors.white60, fontSize: 12),
          )
        else
          for (final r in _reviews)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        r.authorName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '★ ${r.rating}/5',
                        style: const TextStyle(
                          color: Color(0xFFFFB74D),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    r.comment,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

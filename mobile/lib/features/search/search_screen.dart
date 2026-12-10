import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../models/media_item.dart';
import '../../state/app_state.dart';
import '../../widgets/cinema_loader.dart';
import '../../widgets/cinema_skeletons.dart';
import '../../widgets/movie_poster_card.dart';
import '../auth/auth_sheet.dart';
import '../details/media_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  final String initialMediaType;

  const SearchScreen({super.key, this.initialMediaType = 'movie'});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  final _yearController = TextEditingController();
  late String _mediaType;
  int? _selectedGenreId;
  List<MediaItem> _results = [];
  List<Genre> _genres = [];
  bool _searching = false;
  String _error = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _mediaType = widget.initialMediaType;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadGenres());
  }

  Future<void> _loadGenres() async {
    try {
      final genres = await context.read<AppState>().moviesService.getGenres(_mediaType);
      if (mounted) setState(() => _genres = genres);
    } catch (_) {}
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _yearController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    final year = _yearController.text.trim();
    if (trimmed.isEmpty && year.isEmpty && _selectedGenreId == null) {
      setState(() {
        _results = [];
        _error = '';
        _searching = false;
      });
      return;
    }
    setState(() {
      _searching = true;
      _error = '';
    });
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final service = context.read<AppState>().moviesService;
        final items = trimmed.isEmpty && year.isEmpty && _selectedGenreId != null
            ? await service.discoverMoviesByGenre(_selectedGenreId!, mediaType: _mediaType)
            : await service.search(trimmed, mediaType: _mediaType, year: year);
        final filtered = _selectedGenreId == null
            ? items
            : items.where((item) => item.genreIds.contains(_selectedGenreId) || item.genres.any((g) => g.id == _selectedGenreId)).toList();
        if (!mounted) return;
        setState(() {
          _results = filtered;
          _error = '';
          _searching = false;
        });
      } catch (err) {
        if (!mounted) return;
        setState(() {
          _error = err.toString();
          _searching = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final query = _controller.text.trim();
    final hasSearch = query.isNotEmpty || _yearController.text.trim().isNotEmpty || _selectedGenreId != null;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: _onQueryChanged,
          decoration: InputDecoration(
            hintText:
                'Buscar ${_mediaType == 'tv' ? 'series' : 'películas'}…',
            border: InputBorder.none,
            suffixIcon: _controller.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      _controller.clear();
                      _onQueryChanged('');
                    },
                  )
                : null,
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: CinemaSegmentedToggle(
              leftLabel: 'Películas',
              rightLabel: 'Series',
              leftIcon: Icons.movie_outlined,
              rightIcon: Icons.tv_outlined,
              isRightSelected: _mediaType == 'tv',
              onChanged: (isTv) {
                final next = isTv ? 'tv' : 'movie';
                if (_mediaType == next) return;
                setState(() => _mediaType = next);
                _selectedGenreId = null;
                _loadGenres();
                _onQueryChanged(_controller.text);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: DropdownButtonFormField<int?>(
              value: _selectedGenreId,
              decoration: const InputDecoration(labelText: 'Género', isDense: true, border: OutlineInputBorder()),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('Todos los géneros')),
                ..._genres.map((genre) => DropdownMenuItem<int?>(value: genre.id, child: Text(genre.name))),
              ],
              onChanged: (value) { setState(() => _selectedGenreId = value); _onQueryChanged(_controller.text); },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: SizedBox(
              width: 150,
              child: TextField(
                controller: _yearController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                onChanged: (_) => _onQueryChanged(_controller.text),
                decoration: const InputDecoration(
                  labelText: 'Año de estreno',
                  hintText: 'Ej. 2024',
                  counterText: '',
                  prefixIcon: Icon(Icons.calendar_today_outlined, size: 17),
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ),
          Expanded(
            child: !hasSearch
                ? Center(
                    child: CinemaReveal(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FloatingIcon(
                              child: Icon(
                                Icons.search,
                                size: 46,
                                color: AppColors.accent.withValues(alpha: 0.78),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Encuentra tu próxima historia',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Escribe el nombre de una película o serie para buscar en el catálogo TMDB.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : _searching
                    ? const Column(
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: CinemaFilmReelLoader(
                              size: 36,
                              label: 'Buscando en el catálogo…',
                            ),
                          ),
                          Expanded(child: PosterGridSkeleton(count: 4)),
                        ],
                      )
                    : _error.isNotEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                _error,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          )
                        : _results.isEmpty
                            ? Center(
                                child: Text(
                                  'Sin resultados para “$query”.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              )
                            : GridView.builder(
                                padding: const EdgeInsets.all(16),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  childAspectRatio: 2 / 3,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 14,
                                ),
                                itemCount: _results.length,
                                itemBuilder: (context, index) {
                                  final item = _results[index];
                                  final tag = 'search-$_mediaType-${item.id}';
                                  final card = MoviePosterCard(
                                    movie: item,
                                    heroTag: tag,
                                    isFavorite:
                                        appState.favoriteIds.contains(item.id),
                                    onTap: () => Navigator.of(context).push(
                                      CinemaPageRoute(
                                        builder: (_) => MediaDetailScreen(
                                          item: item,
                                          heroTag: tag,
                                        ),
                                      ),
                                    ),
                                    onToggleFavorite: item.mediaType == 'movie'
                                        ? () => appState.toggleFavorite(
                                              item,
                                              onRequireLogin: () =>
                                                  showAuthSheet(context),
                                            )
                                        : null,
                                  );
                                  if (index < 6) {
                                    return CinemaReveal(
                                      delay: CinemaMotion.organicStagger(index),
                                      child: card,
                                    );
                                  }
                                  return card;
                                },
                              ),
          ),
        ],
      ),
    );
  }
}

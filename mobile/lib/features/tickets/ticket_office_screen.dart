import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/config/app_config.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../models/cinema.dart';
import '../../models/media_item.dart';
import '../../services/cinema_features_service.dart';
import '../../state/app_state.dart';
import '../../state/ticket_office_state.dart';
import '../../widgets/cinema_skeletons.dart';
import '../auth/auth_sheet.dart';
import '../events/events_view.dart';
import 'concessions_view.dart';
import 'ticket_booking_screen.dart';

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }
}

class TicketOfficeScreen extends StatefulWidget {
  final int concessionsJumpToken;
  final String? focusConcessionProductId;

  const TicketOfficeScreen({
    super.key,
    this.concessionsJumpToken = 0,
    this.focusConcessionProductId,
  });

  @override
  State<TicketOfficeScreen> createState() => _TicketOfficeScreenState();
}

class _TicketOfficeScreenState extends State<TicketOfficeScreen> {
  bool _showConcessions = false;
  List<CinemaVenue> _venues = cinemaVenues;
  late final List<String> _availableDates;
  late String _selectedDate;
  String _selectedVenueId = cinemaVenues.first.id;

  CinemaVenue get _selectedVenue => _venues.firstWhere(
        (v) => v.id == _selectedVenueId,
        orElse: () => _venues.first,
      );

  @override
  void initState() {
    super.initState();
    final today = dateKey(DateTime.now());
    _availableDates =
        [0, 1, 2, 3, 4].map((offset) => addCalendarDays(today, offset)).toList();
    _selectedDate = _availableDates.first;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCinemas());
  }

  Future<void> _loadCinemas() async {
    try {
      final cinemas = await CinemaFeaturesService(context.read<AppState>().apiClient).fetchCinemas();
      if (!mounted || cinemas.isEmpty) return;
      setState(() {
        _venues = cinemas;
        if (!_venues.any((v) => v.id == _selectedVenueId)) _selectedVenueId = _venues.first.id;
      });
    } catch (_) { /* Conserva la taquilla local sin conexión. */ }
  }

  @override
  void didUpdateWidget(covariant TicketOfficeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.concessionsJumpToken != oldWidget.concessionsJumpToken) {
      setState(() => _showConcessions = true);
    }
  }

  Future<void> _chooseMovie(MediaItem movie, bool presale) async {
    final appState = context.read<AppState>();
    var user = appState.authUser;
    if (user == null) {
      final logged = await showAuthSheet(context);
      if (!logged || !mounted) return;
      user = context.read<AppState>().authUser;
      if (user == null) return;
    }

    if (!mounted) return;
    final venue = _selectedVenue;
    final today = dateKey(DateTime.now());
    final release = movie.releaseDate;
    final effectiveDate = presale &&
            release != null &&
            release.isNotEmpty &&
            release.compareTo(today) >= 0 &&
            _selectedDate.compareTo(release) < 0
        ? release
        : _selectedDate;

    List<Map<String, dynamic>> scheduled = [];
    if (venue.databaseId != null) {
      try {
        scheduled = await CinemaFeaturesService(appState.apiClient).fetchScreenings(movieId: movie.id, date: effectiveDate, cinemaId: venue.databaseId);
      } catch (_) {}
    }
    final selection = await showModalBottomSheet<({String roomId, String time, CinemaRoom? room})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ShowtimePickerSheet(
        movie: movie,
        presale: presale,
        venue: venue,
        date: effectiveDate,
        scheduled: scheduled,
      ),
    );
    if (selection == null || !mounted) return;

    await Navigator.of(context).push(
      CinemaPageRoute(
        builder: (_) => TicketBookingScreen(
          movie: movie,
          presale: presale,
          initialVenueId: venue.id,
          initialRoomId: selection.roomId,
          initialTime: selection.time,
          initialDate: effectiveDate,
          initialVenue: venue,
          initialRoom: selection.room,
          customerEmail: user!.email,
          customerName: user.displayName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final officeState = context.watch<TicketOfficeState>();
    final isDark = appState.isDark;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.lightBorder;
    const concessionsLabel = 'Dulcería';

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: () => officeState.loadBillboard(force: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 18),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'CIN SEVEN · TU CINE, TU NOCHE',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.0,
                  ),
                ),
                const SizedBox(height: 10),
                Text.rich(
                  const TextSpan(
                    text: 'La función\n',
                    children: [
                      TextSpan(
                        text: 'comienza aquí.',
                        style: TextStyle(color: AppColors.accent),
                      ),
                    ],
                  ),
                  style: Theme.of(context)
                      .textTheme
                      .displaySmall
                      ?.copyWith(fontSize: 38, height: 1.0),
                ),
                const SizedBox(height: 10),
                Text(
                  'Elige película, horario y asiento, o consulta el catálogo de dulcería antes de tu función.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        height: 1.55,
                      ),
                ),
                const SizedBox(height: 18),
                CinemaSegmentedToggle(
                  leftLabel: 'Cartelera y preventa',
                  rightLabel: concessionsLabel,
                  leftIcon: Icons.local_movies_outlined,
                  rightIcon: Icons.shopping_bag_outlined,
                  isRightSelected: _showConcessions,
                  onChanged: (show) => setState(() => _showConcessions = show),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AnimatedSwitcher(
            duration: CinemaMotion.fast,
            switchInCurve: CinemaMotion.easeOut,
            child: _showConcessions
                ? ConcessionsView(
                    key: ValueKey('dulceria-${widget.concessionsJumpToken}'),
                    initialFocusProductId: widget.focusConcessionProductId,
                  )
                : KeyedSubtree(
                    key: const ValueKey('billboard'),
                    child: _buildBillboard(context, officeState),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillboard(BuildContext context, TicketOfficeState officeState) {
    if (officeState.loading && officeState.nowPlaying.isEmpty) {
      return const PosterGridSkeleton(
        count: 4,
        shrinkWrap: true,
        childAspectRatio: 0.58,
      );
    }
    if (officeState.error.isNotEmpty && officeState.nowPlaying.isEmpty) {
      return Column(
        children: [
          Text(
            officeState.error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => officeState.loadBillboard(force: true),
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Reintentar'),
          ),
        ],
      );
    }

    final nowPlaying = officeState.nowPlaying.take(8).toList();
    final presale = officeState.presaleMovies.take(8).toList();
    final isDark = context.read<AppState>().isDark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Selector de complejo desde la taquilla
        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 13,
              color: AppColors.accent,
            ),
            const SizedBox(width: 6),
            const Text(
              'COMPLEJO',
              style: TextStyle(
                color: AppColors.accent,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.6,
              ),
            ),
            const Spacer(),
            Text(
              _selectedVenue.district,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (int i = 0; i < _venues.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                CinemaPressable(
                  onTap: () =>
                      setState(() => _selectedVenueId = _venues[i].id),
                  child: AnimatedContainer(
                    duration: CinemaMotion.fast,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: _selectedVenueId == _venues[i].id
                          ? AppColors.accent.withValues(alpha: 0.2)
                          : (isDark
                              ? const Color(0xFF17161C)
                              : const Color(0xFFF3F0F6)),
                      border: Border.all(
                        color: _selectedVenueId == _venues[i].id
                            ? AppColors.accent
                            : (isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : AppColors.lightBorder),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _venues[i].shortName,
                          style: TextStyle(
                            color: isDark ? Colors.white : AppColors.lightText,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          _venues[i].district,
                          style: TextStyle(
                            color: _selectedVenueId == _venues[i].id
                                ? AppColors.accent
                                : (isDark
                                    ? const Color(0xFFA098A6)
                                    : AppColors.lightMuted),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Selector de día de función (automático en el día actual)
        Row(
          children: [
            const Icon(
              Icons.calendar_today_outlined,
              size: 13,
              color: AppColors.accent,
            ),
            const SizedBox(width: 6),
            const Text(
              'DÍA DE FUNCIÓN',
              style: TextStyle(
                color: AppColors.accent,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.6,
              ),
            ),
            const Spacer(),
            Text(
              _selectedDate == _availableDates.first
                  ? 'Hoy · ${formatScreeningDate(_selectedDate)}'
                  : formatScreeningDate(_selectedDate),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (int i = 0; i < _availableDates.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                CinemaPressable(
                  onTap: () =>
                      setState(() => _selectedDate = _availableDates[i]),
                  child: AnimatedContainer(
                    duration: CinemaMotion.fast,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: _selectedDate == _availableDates[i]
                          ? AppColors.accent.withValues(alpha: 0.2)
                          : (isDark
                              ? const Color(0xFF17161C)
                              : const Color(0xFFF3F0F6)),
                      border: Border.all(
                        color: _selectedDate == _availableDates[i]
                            ? AppColors.accent
                            : (isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : AppColors.lightBorder),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          i == 0
                              ? 'HOY'
                              : (i == 1 ? 'MAÑANA' : 'PRÓXIMO'),
                          style: TextStyle(
                            color: _selectedDate == _availableDates[i]
                                ? AppColors.accent
                                : (isDark
                                    ? const Color(0xFFA098A6)
                                    : AppColors.lightMuted),
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatScreeningDate(_availableDates[i]),
                          style: TextStyle(
                            color: isDark ? Colors.white : AppColors.lightText,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'HOY EN CIN SEVEN',
          style: TextStyle(
            color: AppColors.accent,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.8,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'En cartelera',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'Películas disponibles en nuestras salas y funciones.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        if (nowPlaying.isNotEmpty)
          _OfficeMovieGrid(
            movies: nowPlaying,
            presale: false,
            onSelect: (m) => _chooseMovie(m, false),
          )
        else
          Text(
            'No hay películas disponibles en cartelera en este momento.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        const SizedBox(height: 30),
        const Divider(),
        const SizedBox(height: 22),
        const Text(
          'SÉ DE LOS PRIMEROS',
          style: TextStyle(
            color: AppColors.accent,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.8,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Preventa',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'Aparta tus asientos para próximos estrenos.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (presale.isNotEmpty && presale.first.releaseDate?.isNotEmpty == true) ...[
          const SizedBox(height: 12),
          _ReleaseCountdownCard(movie: presale.first),
        ],
        const SizedBox(height: 16),
        if (presale.isNotEmpty)
          _OfficeMovieGrid(
            movies: presale,
            presale: true,
            onSelect: (m) => _chooseMovie(m, true),
          )
        else
          Text(
            'No hay estrenos próximos disponibles para preventa.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        const SizedBox(height: 30),
        const Divider(),
        const SizedBox(height: 22),
        const EventsView(),
      ],
    );
  }
}

class _ReleaseCountdownCard extends StatelessWidget {
  final MediaItem movie;
  const _ReleaseCountdownCard({required this.movie});

  @override
  Widget build(BuildContext context) {
    final release = DateTime.tryParse(movie.releaseDate ?? '');
    if (release == null) return const SizedBox.shrink();
    final now = DateTime.now();
    final days = DateTime(release.year, release.month, release.day)
        .difference(DateTime(now.year, now.month, now.day)).inDays;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.accent.withValues(alpha: 0.32))),
      child: Row(children: [
        const Icon(Icons.hourglass_bottom_rounded, color: AppColors.accent),
        const SizedBox(width: 10),
        Expanded(child: Text('Próximo estreno · ${movie.displayTitle}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
        Text(days <= 0 ? 'HOY' : '$days días', style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w900)),
      ]),
    );
  }
}

class _OfficeMovieGrid extends StatelessWidget {
  final List<MediaItem> movies;
  final bool presale;
  final void Function(MediaItem movie) onSelect;

  const _OfficeMovieGrid({
    required this.movies,
    required this.presale,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.56,
        crossAxisSpacing: 12,
        mainAxisSpacing: 16,
      ),
      itemCount: movies.length,
      itemBuilder: (context, index) {
        final movie = movies[index];
        final posterUrl = AppConfig.tmdbImageUrl(movie.posterPath);
        final subText = presale && movie.releaseDate?.isNotEmpty == true
            ? 'Estreno · ${formatScreeningDate(movie.releaseDate!)}'
            : '★ ${movie.voteAverage?.toStringAsFixed(1) ?? '—'} · ${movie.year}';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: CinemaPressable(
                onTap: () => onSelect(movie),
                pressedScale: 0.96,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (posterUrl.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: posterUrl,
                          fit: BoxFit.cover,
                        )
                      else
                        Container(color: const Color(0xFF18151E)),
                      Positioned(
                        top: 10,
                        left: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: presale
                                ? const Color(0xFFB82F4A)
                                : const Color(0xFFF14768),
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(4),
                            ),
                          ),
                          child: Text(
                            presale ? 'PREVENTA' : 'CARTELERA',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              movie.displayTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              subText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10),
            ),
            const SizedBox(height: 6),
            OutlinedButton(
              onPressed: () => onSelect(movie),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.accent,
                backgroundColor: AppColors.accent.withValues(alpha: 0.08),
                side: BorderSide(
                  color: AppColors.accent.withValues(alpha: 0.45),
                ),
                padding: const EdgeInsets.symmetric(vertical: 7),
                minimumSize: const Size(0, 32),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    presale ? 'Preventa' : 'Funciones',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward, size: 13),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Menú inferior para elegir únicamente sala (en acordeón) y horario.
class _ShowtimePickerSheet extends StatefulWidget {
  final MediaItem movie;
  final bool presale;
  final CinemaVenue venue;
  final String date;
  final List<Map<String, dynamic>> scheduled;

  const _ShowtimePickerSheet({
    required this.movie,
    required this.presale,
    required this.venue,
    required this.date,
    this.scheduled = const [],
  });

  @override
  State<_ShowtimePickerSheet> createState() => _ShowtimePickerSheetState();
}

class _ShowtimePickerSheetState extends State<_ShowtimePickerSheet> {
  late String _selectedRoomId;
  late String _selectedTime;
  String? _expandedRoomId;

  CinemaRoom get _selectedRoom => widget.venue.rooms.firstWhere(
        (r) => r.id == _selectedRoomId,
        orElse: () => widget.venue.rooms.first,
      );

  List<String> _timesFor(CinemaRoom room) {
    final matching = widget.scheduled.where((item) {
      final hall = item['hall'];
      return hall is Map && '${hall['slug']}' == room.id;
    }).map((item) => '${item['screeningTime']}').toList();
    return widget.scheduled.isEmpty ? room.times : matching;
  }

  CinemaRoom? _databaseRoom(String roomId, String time) {
    final item = widget.scheduled.where((entry) {
      final hall = entry['hall'];
      return hall is Map && '${hall['slug']}' == roomId && '${entry['screeningTime']}' == time;
    }).firstOrNull;
    if (item == null || item['hall'] is! Map) return null;
    return CinemaRoom.fromJson({
      ...Map<String, dynamic>.from(item['hall'] as Map),
      'price': item['price'],
    });
  }

  @override
  void initState() {
    super.initState();
    final first = widget.venue.rooms.firstWhere(
      (room) => _timesFor(room).isNotEmpty,
      orElse: () => widget.venue.rooms.first,
    );
    _selectedRoomId = first.id;
    _expandedRoomId = first.id;
    final firstTimes = _timesFor(first);
    _selectedTime = firstTimes.isEmpty
        ? (first.times.isEmpty ? '19:00' : first.times.first)
        : firstTimes.length > 1
            ? firstTimes[1]
            : firstTimes.first;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppState>().isDark;
    final sheetBg = isDark ? const Color(0xFF131117) : const Color(0xFFFBFAFF);
    final dockBg = isDark ? const Color(0xFF111014) : AppColors.lightSurface;
    final cardBg = isDark ? const Color(0xFF1A1720) : Colors.white;
    final selectedCardBg =
        isDark ? const Color(0xFF1F161E) : const Color(0xFFFFF2F4);
    final chipBg = isDark ? const Color(0xFF251F2B) : const Color(0xFFF3EFF6);
    final ink = isDark ? Colors.white : AppColors.lightText;
    final muted = isDark ? const Color(0xFFA79FAC) : AppColors.lightMuted;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.lightBorder;
    final posterUrl =
        AppConfig.tmdbImageUrl(widget.movie.posterPath, size: 'w185');
    final isToday = widget.date == dateKey(DateTime.now());

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.22)
                  : Colors.black.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: posterUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: posterUrl,
                          width: 44,
                          height: 62,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          width: 44,
                          height: 62,
                          color: isDark
                              ? const Color(0xFF28171D)
                              : const Color(0xFFEDE8F2),
                          child: Icon(
                            Icons.movie_outlined,
                            color: muted,
                            size: 18,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.venue.shortName} · ${isToday ? 'Hoy' : formatScreeningDate(widget.date)}',
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.movie.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Elige sala y horario para continuar a los asientos 3D',
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: muted),
                  tooltip: 'Cerrar',
                ),
              ],
            ),
          ),
          Divider(height: 1, color: border),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              itemCount: widget.venue.rooms.length,
              separatorBuilder: (_, _) => const SizedBox(height: 9),
              itemBuilder: (context, index) {
                final room = widget.venue.rooms[index];
                final isExpanded = _expandedRoomId == room.id;
                final isSelectedRoom = _selectedRoomId == room.id;

                return AnimatedContainer(
                  duration: CinemaMotion.fast,
                  decoration: BoxDecoration(
                    color: isSelectedRoom ? selectedCardBg : cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelectedRoom
                          ? AppColors.accent.withValues(alpha: 0.75)
                          : border,
                    ),
                  ),
                  child: Column(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          if (widget.scheduled.isNotEmpty && _timesFor(room).isEmpty) return;
                          setState(() => _expandedRoomId = isExpanded ? null : room.id);
                        },
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelectedRoom
                                      ? AppColors.accent.withValues(alpha: 0.18)
                                      : (isDark
                                          ? Colors.white.withValues(alpha: 0.06)
                                          : const Color(0xFFF1EDF5)),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  room.format.split(' · ').first,
                                  style: TextStyle(
                                    color: isSelectedRoom
                                        ? AppColors.accent
                                        : muted,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      room.name,
                                      style: TextStyle(
                                        color: ink,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '${room.format} · Desde \$${room.price} MXN',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelectedRoom)
                                Container(
                                  margin: const EdgeInsets.only(right: 4),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    _selectedTime,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              AnimatedRotation(
                                turns: isExpanded ? 0.5 : 0.0,
                                duration: CinemaMotion.fast,
                                child: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: muted,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      AnimatedSize(
                        duration: CinemaMotion.fast,
                        curve: CinemaMotion.easeOut,
                        child: isExpanded
                            ? Container(
                                width: double.infinity,
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  2,
                                  12,
                                  12,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(color: border),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: _timesFor(room).map((t) {
                                        final active = isSelectedRoom &&
                                            _selectedTime == t;
                                        return CinemaPressable(
                                          onTap: () => setState(() {
                                            _selectedRoomId = room.id;
                                            _selectedTime = t;
                                          }),
                                          child: AnimatedContainer(
                                            duration: CinemaMotion.fast,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 13,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              color: active
                                                  ? AppColors.accent
                                                  : chipBg,
                                              border: Border.all(
                                                color: active
                                                    ? const Color(0xFFFF8893)
                                                    : border,
                                              ),
                                            ),
                                            child: Text(
                                              t,
                                              style: TextStyle(
                                                color: active
                                                    ? Colors.white
                                                    : ink,
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              MediaQuery.of(context).padding.bottom + 14,
            ),
            decoration: BoxDecoration(
              color: dockBg,
              border: Border(top: BorderSide(color: border)),
            ),
            child: CinemaPressable(
              onTap: () => Navigator.of(context).pop(
                (roomId: _selectedRoomId, time: _selectedTime, room: _databaseRoom(_selectedRoomId, _selectedTime)),
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEF3449), Color(0xFFA3162D)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  'Elegir asientos · ${_selectedRoom.name} ($_selectedTime)',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

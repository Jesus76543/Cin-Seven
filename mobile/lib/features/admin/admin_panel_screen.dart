import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/cinema_features_service.dart';
import '../../state/app_state.dart';

extension _AdminFirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }
}

class AdminPanelScreen extends StatefulWidget {
  final bool embedded;

  const AdminPanelScreen({super.key, this.embedded = false});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  Map<String, int> _stats = {};
  List<CinematicEventItem> _events = [];
  List<Map<String, dynamic>> _managedMovies = [];
  List<Map<String, dynamic>> _cinemas = [];
  List<Map<String, dynamic>> _screenings = [];
  bool _loading = true;
  String _error = '';

  final _title = TextEditingController();
  final _category = TextEditingController(text: 'Maratón');
  final _description = TextEditingController();
  final _date = TextEditingController(text: '2026-12-25');
  final _venue = TextEditingController(text: 'CIN SEVEN · Reforma');
  final _price = TextEditingController(text: '180');
  final _movieId = TextEditingController();
  final _movieTitle = TextEditingController();
  final _poster = TextEditingController();
  final _catalogMovieId = TextEditingController();
  final _catalogMovieTitle = TextEditingController();
  final _catalogMoviePoster = TextEditingController();
  final _catalogMovieDate = TextEditingController();
  String _catalogMovieType = 'movie';
  final _showtime = TextEditingController(text: '19:00');
  final _hallSlug = TextEditingController(text: 'sala-nueva');
  final _hallName = TextEditingController(text: 'Sala nueva');
  final _hallFormat = TextEditingController(text: '2D · Español');
  final _hallTimes = TextEditingController(text: '13:00, 16:00, 19:00');
  final _hallPrice = TextEditingController(text: '100');
  final _hallSurcharge = TextEditingController(text: '25');
  int? _cinemaId;
  int? _hallId;

  CinemaFeaturesService get _service =>
      CinemaFeaturesService(context.read<AppState>().apiClient);
  List<Map<String, dynamic>> get _selectedHalls {
    final cinema = _cinemas.where((c) => _id(c['id']) == _cinemaId).firstOrNull;
    return (cinema?['halls'] as List? ?? const [])
        .whereType<Map>().map((h) => Map<String, dynamic>.from(h)).toList();
  }
  static int? _id(dynamic value) => value is num ? value.toInt() : int.tryParse('$value');

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() {
    for (final c in [_title, _category, _description, _date, _venue, _price, _movieId, _movieTitle, _poster, _catalogMovieId, _catalogMovieTitle, _catalogMoviePoster, _catalogMovieDate, _showtime, _hallSlug, _hallName, _hallFormat, _hallTimes, _hallPrice, _hallSurcharge]) { c.dispose(); }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = ''; });
    try {
      final values = await Future.wait([
        _service.fetchAdminSummary(), _service.fetchEvents(),
        _service.fetchAdminCinemas(), _service.fetchAdminScreenings(),
        _service.fetchAdminMovies(),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = values[0] as Map<String, int>;
        _events = values[1] as List<CinematicEventItem>;
        _cinemas = values[2] as List<Map<String, dynamic>>;
        _screenings = values[3] as List<Map<String, dynamic>>;
        _managedMovies = values[4] as List<Map<String, dynamic>>;
        _cinemaId ??= _id(_cinemas.firstOrNull?['id']);
        _hallId ??= _id(_selectedHalls.firstOrNull?['id']);
      });
    } catch (e) { if (mounted) setState(() => _error = e.toString()); }
    finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _createEvent() async {
    try {
      await _service.createAdminEvent(title: _title.text.trim(), category: _category.text.trim(), description: _description.text.trim(), eventDate: _date.text.trim(), venueName: _venue.text.trim(), price: int.tryParse(_price.text) ?? 150);
      _title.clear(); _description.clear(); await _load();
    } catch (e) { _toast(e); }
  }

  Future<void> _createScreening() async {
    if (_cinemaId == null || _hallId == null) return;
    try {
      await _service.createScreening(cinemaId: _cinemaId!, hallId: _hallId!, movieId: int.parse(_movieId.text.trim()), movieTitle: _movieTitle.text.trim(), screeningDate: _date.text.trim(), screeningTime: _showtime.text.trim(), price: int.tryParse(_price.text) ?? 100, posterPath: _poster.text);
      _movieId.clear(); _movieTitle.clear(); _poster.clear(); await _load();
    } catch (e) { _toast(e); }
  }

  Future<void> _createManagedMovie() async {
    try {
      await _service.createManagedMovie(
        tmdbId: int.parse(_catalogMovieId.text.trim()),
        mediaType: _catalogMovieType,
        title: _catalogMovieTitle.text.trim(),
        posterPath: _catalogMoviePoster.text,
        releaseDate: _catalogMovieDate.text,
      );
      _catalogMovieId.clear(); _catalogMovieTitle.clear(); _catalogMoviePoster.clear(); _catalogMovieDate.clear();
      await _load();
    } catch (e) { _toast(e); }
  }

  Future<void> _createHall() async {
    if (_cinemaId == null) return;
    try {
      await _service.createHall(cinemaId: _cinemaId!, slug: _hallSlug.text.trim(), name: _hallName.text.trim(), format: _hallFormat.text.trim(), price: int.parse(_hallPrice.text), premiumSurcharge: int.parse(_hallSurcharge.text), times: _hallTimes.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList());
      _hallSlug.text = 'sala-nueva'; _hallName.text = 'Sala nueva'; await _load();
    } catch (e) { _toast(e); }
  }

  void _toast(Object e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }

  Future<void> _editHall(Map<String, dynamic> hall) async {
    final id = _id(hall['id']); if (id == null) return;
    final name = TextEditingController(text: '${hall['name'] ?? ''}');
    final format = TextEditingController(text: '${hall['format'] ?? ''}');
    final price = TextEditingController(text: '${hall['price'] ?? 100}');
    final surcharge = TextEditingController(text: '${hall['premiumSurcharge'] ?? 0}');
    final times = TextEditingController(text: ((hall['times'] as List?) ?? const []).join(', '));
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text('Editar ${hall['name'] ?? 'sala'}'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final pair in [(name, 'Nombre'), (format, 'Formato'), (price, 'Precio MXN'), (surcharge, 'Recargo premium'), (times, 'Horarios (separados por coma)')])
          Padding(padding: const EdgeInsets.only(bottom: 8), child: TextField(controller: pair.$1, decoration: InputDecoration(labelText: pair.$2), keyboardType: pair.$2.contains('MXN') || pair.$2.contains('premium') ? TextInputType.number : TextInputType.text)),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar'))],
    ));
    if (ok == true) {
      try { await _service.updateHall(id: id, name: name.text.trim(), format: format.text.trim(), price: int.parse(price.text), premiumSurcharge: int.parse(surcharge.text), times: times.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList()); await _load(); }
      catch (e) { _toast(e); }
    }
    for (final c in [name, format, price, surcharge, times]) { c.dispose(); }
  }

  Widget _field(TextEditingController controller, String label, {TextInputType? keyboard}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextField(controller: controller, keyboardType: keyboard, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true)),
  );

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppState>().isDark;
    final card = isDark ? const Color(0xFF1A1822) : Colors.white;
    final ink = isDark ? Colors.white : AppColors.lightText;
    final body = _loading
        ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
        : _error.isNotEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error, textAlign: TextAlign.center),
                ),
              )
            : RefreshIndicator(
                color: AppColors.accent,
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final e in _stats.entries)
                          Container(
                            width: 105,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: card,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${e.value}',
                                  style: const TextStyle(
                                    color: AppColors.accent,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  _statLabel(e.key),
                                  style: TextStyle(
                                    color: ink,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _section('Catálogo administrado (${_managedMovies.length})'),
                    Text(
                      'Añade títulos usando el ID TMDB. Los títulos activos quedan publicados en la API y disponibles para programar funciones.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    _field(_catalogMovieId, 'ID de TMDB', keyboard: TextInputType.number),
                    DropdownButtonFormField<String>(
                      initialValue: _catalogMovieType,
                      decoration: const InputDecoration(
                        labelText: 'Tipo',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'movie', child: Text('Película')),
                        DropdownMenuItem(value: 'tv', child: Text('Serie')),
                      ],
                      onChanged: (v) => setState(() => _catalogMovieType = v ?? 'movie'),
                    ),
                    const SizedBox(height: 8),
                    _field(_catalogMovieTitle, 'Título'),
                    _field(_catalogMoviePoster, 'Ruta del póster (opcional)'),
                    _field(_catalogMovieDate, 'Estreno (YYYY-MM-DD, opcional)'),
                    FilledButton.icon(
                      onPressed: _createManagedMovie,
                      icon: const Icon(Icons.add),
                      label: const Text('Añadir título al catálogo'),
                      style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
                    ),
                    for (final movie in _managedMovies)
                      Card(
                        color: card,
                        child: SwitchListTile(
                          value: movie['active'] == true || movie['active'] == 1,
                          title: Text('${movie['title'] ?? ''}', style: TextStyle(color: ink)),
                          subtitle: Text(
                            'TMDB ${movie['tmdbId'] ?? movie['tmdb_id']} · ${movie['mediaType'] ?? movie['media_type']} · ${movie['releaseDate'] ?? movie['release_date'] ?? 'Sin fecha'}',
                            style: TextStyle(color: ink.withValues(alpha: .7), fontSize: 12),
                          ),
                          secondary: IconButton(
                            tooltip: 'Eliminar del catálogo',
                            icon: const Icon(Icons.delete_outline, color: AppColors.accent),
                            onPressed: () async {
                              try {
                                await _service.deleteManagedMovie(_id(movie['id'])!);
                                await _load();
                              } catch (e) {
                                _toast(e);
                              }
                            },
                          ),
                          onChanged: (active) async {
                            try {
                              await _service.updateManagedMovie(movie, active: active);
                              await _load();
                            } catch (e) {
                              _toast(e);
                            }
                          },
                        ),
                      ),
                    const SizedBox(height: 20),
                    _section('Programar película / función'),
                    Text(
                      'Añade una función asociada a un título de TMDB. El ID se encuentra en la URL de su ficha.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      initialValue: _cinemaId,
                      decoration: const InputDecoration(
                        labelText: 'Cine',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: _cinemas
                          .map((c) => DropdownMenuItem(value: _id(c['id']), child: Text('${c['name']}')))
                          .toList(),
                      onChanged: (v) => setState(() {
                        _cinemaId = v;
                        _hallId = _id(_selectedHalls.firstOrNull?['id']);
                      }),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      initialValue: _hallId,
                      decoration: const InputDecoration(
                        labelText: 'Sala',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: _selectedHalls
                          .map((h) => DropdownMenuItem(value: _id(h['id']), child: Text('${h['name']}')))
                          .toList(),
                      onChanged: (v) => setState(() => _hallId = v),
                    ),
                    const SizedBox(height: 8),
                    _field(_movieId, 'ID de película TMDB', keyboard: TextInputType.number),
                    _field(_movieTitle, 'Título'),
                    _field(_poster, 'Ruta del póster (opcional)'),
                    Row(
                      children: [
                        Expanded(child: _field(_date, 'Fecha (YYYY-MM-DD)')),
                        const SizedBox(width: 8),
                        Expanded(child: _field(_showtime, 'Hora (HH:MM)')),
                      ],
                    ),
                    _field(_price, 'Precio MXN', keyboard: TextInputType.number),
                    FilledButton.icon(
                      onPressed: _createScreening,
                      icon: const Icon(Icons.add),
                      label: const Text('Publicar función'),
                      style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
                    ),
                    const SizedBox(height: 20),
                    _section('Funciones publicadas (${_screenings.length})'),
                    for (final s in _screenings)
                      Card(
                        color: card,
                        child: ListTile(
                          title: Text('${s['movieTitle']}', style: TextStyle(color: ink)),
                          subtitle: Text(
                            '${s['screeningDate']} · ${s['screeningTime']} · \$${s['price']} · ${((s['hall'] as Map?)?['name']) ?? ''}',
                            style: TextStyle(color: ink.withValues(alpha: .7), fontSize: 12),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppColors.accent),
                            onPressed: () async {
                              try {
                                await _service.deleteScreening(_id(s['id'])!);
                                await _load();
                              } catch (e) {
                                _toast(e);
                              }
                            },
                          ),
                        ),
                      ),
                    const SizedBox(height: 18),
                    _section('Salas y horarios'),
                    for (final cinema in _cinemas)
                      ExpansionTile(
                        title: Text('${cinema['name']}'),
                        children: [
                          for (final h in ((cinema['halls'] as List?) ?? const [])
                              .whereType<Map>()
                              .map((e) => Map<String, dynamic>.from(e)))
                            ListTile(
                              title: Text('${h['name']}'),
                              subtitle: Text(
                                'Horarios: ${((h['times'] as List?) ?? const []).join(' · ')}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Editar sala',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => _editHall(h),
                                  ),
                                  IconButton(
                                    tooltip: 'Eliminar sala',
                                    icon: const Icon(Icons.delete_outline, color: AppColors.accent),
                                    onPressed: () async {
                                      try {
                                        await _service.deleteHall(_id(h['id'])!);
                                        await _load();
                                      } catch (e) {
                                        _toast(e);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 10),
                    _field(_hallSlug, 'Identificador nuevo (minúsculas y guiones)'),
                    _field(_hallName, 'Nombre de la sala'),
                    _field(_hallFormat, 'Formato / idioma'),
                    Row(
                      children: [
                        Expanded(child: _field(_hallPrice, 'Precio', keyboard: TextInputType.number)),
                        const SizedBox(width: 8),
                        Expanded(child: _field(_hallSurcharge, 'Recargo', keyboard: TextInputType.number)),
                      ],
                    ),
                    _field(_hallTimes, 'Horarios (HH:MM separados por coma)'),
                    FilledButton.icon(
                      onPressed: _createHall,
                      icon: const Icon(Icons.add),
                      label: const Text('Crear sala'),
                      style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
                    ),
                    const SizedBox(height: 18),
                    _section('Eventos (${_events.length})'),
                    _field(_title, 'Título del evento'),
                    _field(_category, 'Categoría'),
                    _field(_description, 'Descripción'),
                    _field(_venue, 'Sede'),
                    FilledButton(
                      onPressed: _createEvent,
                      style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
                      child: const Text('Publicar evento'),
                    ),
                    for (final event in _events)
                      Card(
                        color: card,
                        child: ListTile(
                          title: Text(event.title, style: TextStyle(color: ink)),
                          subtitle: Text(
                            '${event.eventDate} · ${event.venueName} · \$${event.price}',
                            style: TextStyle(color: ink.withValues(alpha: .7), fontSize: 12),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppColors.accent),
                            onPressed: () async {
                              try {
                                await _service.deleteAdminEvent(event.id);
                                await _load();
                              } catch (e) {
                                _toast(e);
                              }
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel Administrativo'),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))],
      ),
      body: body,
    );
  }

  String _statLabel(String key) {
    return switch (key) {
      'users' => 'USUARIOS',
      'employees' => 'EMPLEADOS',
      'pendingEmployees' => 'PENDIENTES',
      'tickets' => 'BOLETOS',
      'scannedTickets' => 'ESCANEADOS',
      'events' => 'EVENTOS',
      'cinemas' => 'COMPLEJOS',
      'reviews' => 'RESEÑAS',
      'halls' => 'SALAS',
      'screenings' => 'FUNCIONES',
      'movies' => 'PELÍCULAS',
      _ => key.toUpperCase(),
    };
  }

  Widget _section(String label) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Text(
          label,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      );
}

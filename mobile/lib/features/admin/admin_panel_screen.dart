import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/cinema_features_service.dart';
import '../../state/app_state.dart';

class AdminPanelScreen extends StatefulWidget {
  final bool embedded;

  const AdminPanelScreen({super.key, this.embedded = false});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  Map<String, int> _stats = {};
  List<CinematicEventItem> _events = [];
  bool _loading = true;
  String _error = '';

  final _titleCtrl = TextEditingController();
  final _catCtrl = TextEditingController(text: 'Maratón');
  final _descCtrl = TextEditingController();
  final _dateCtrl = TextEditingController(text: '2026-12-25');
  final _venueCtrl = TextEditingController(text: 'CIN SEVEN · Reforma');
  final _priceCtrl = TextEditingController(text: '180');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _catCtrl.dispose();
    _descCtrl.dispose();
    _dateCtrl.dispose();
    _venueCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    final service = CinemaFeaturesService(context.read<AppState>().apiClient);
    try {
      final results = await Future.wait([
        service.fetchAdminSummary(),
        service.fetchEvents(),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as Map<String, int>;
        _events = results[1] as List<CinematicEventItem>;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createEvent() async {
    if (_titleCtrl.text.trim().isEmpty || _descCtrl.text.trim().isEmpty) return;
    final service = CinemaFeaturesService(context.read<AppState>().apiClient);
    try {
      await service.createAdminEvent(
        title: _titleCtrl.text.trim(),
        category: _catCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        eventDate: _dateCtrl.text.trim(),
        venueName: _venueCtrl.text.trim(),
        price: int.tryParse(_priceCtrl.text.trim()) ?? 150,
      );
      _titleCtrl.clear();
      _descCtrl.clear();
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
    final isDark = context.watch<AppState>().isDark;
    final bg = isDark ? const Color(0xFF111014) : AppColors.lightBg;
    final cardBg = isDark ? const Color(0xFF1A1822) : Colors.white;
    final ink = isDark ? Colors.white : AppColors.lightText;
    final muted = isDark ? const Color(0xFFA79FAC) : AppColors.lightMuted;

    final content = _loading
        ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
        : _error.isNotEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error, style: TextStyle(color: muted)),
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
                        for (final entry in _stats.entries)
                          Container(
                            width: 104,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${entry.value}',
                                  style: const TextStyle(
                                    color: AppColors.accent,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  _statLabel(entry.key),
                                  style: TextStyle(
                                    color: muted,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Nuevo evento cinematográfico',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(color: ink, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Título del evento',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _descCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _dateCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Fecha (YYYY-MM-DD)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _priceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Precio MXN',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: _createEvent,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent,
                      ),
                      child: const Text('Publicar evento'),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Eventos activos (${_events.length})',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(color: ink, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    for (final ev in _events)
                      Card(
                        color: cardBg,
                        child: ListTile(
                          title: Text(ev.title, style: TextStyle(color: ink)),
                          subtitle: Text(
                            '${ev.eventDate} · ${ev.venueName} · \$${ev.price}',
                            style: TextStyle(color: muted, fontSize: 12),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: AppColors.accent),
                            onPressed: () async {
                              await CinemaFeaturesService(
                                context.read<AppState>().apiClient,
                              ).deleteAdminEvent(ev.id);
                              await _load();
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              );

    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: const Text('Panel Administrativo'),
      ),
      body: content,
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
      _ => key.toUpperCase(),
    };
  }
}

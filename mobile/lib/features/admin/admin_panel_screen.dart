import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/cinema_features_service.dart';
import '../../state/app_state.dart';
import 'sections/admin_events_section.dart';
import 'sections/admin_halls_section.dart';
import 'sections/admin_movies_section.dart';
import 'sections/admin_screenings_section.dart';
import 'sections/admin_stats_grid.dart';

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

  CinemaFeaturesService get _service =>
      CinemaFeaturesService(context.read<AppState>().apiClient);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final values = await Future.wait([
        _service.fetchAdminSummary(),
        _service.fetchEvents(),
        _service.fetchAdminCinemas(),
        _service.fetchAdminScreenings(),
        _service.fetchAdminMovies(),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = values[0] as Map<String, int>;
        _events = values[1] as List<CinematicEventItem>;
        _cinemas = values[2] as List<Map<String, dynamic>>;
        _screenings = values[3] as List<Map<String, dynamic>>;
        _managedMovies = values[4] as List<Map<String, dynamic>>;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(e.toString())),
    );
  }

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
                    AdminStatsGrid(
                      stats: _stats,
                      cardColor: card,
                      inkColor: ink,
                    ),
                    const SizedBox(height: 20),
                    AdminMoviesSection(
                      movies: _managedMovies,
                      service: _service,
                      cardColor: card,
                      inkColor: ink,
                      onRefresh: _load,
                      onError: _toast,
                    ),
                    const SizedBox(height: 20),
                    AdminScreeningsSection(
                      cinemas: _cinemas,
                      screenings: _screenings,
                      service: _service,
                      cardColor: card,
                      inkColor: ink,
                      onRefresh: _load,
                      onError: _toast,
                    ),
                    const SizedBox(height: 18),
                    AdminHallsSection(
                      cinemas: _cinemas,
                      service: _service,
                      onRefresh: _load,
                      onError: _toast,
                    ),
                    const SizedBox(height: 18),
                    AdminEventsSection(
                      events: _events,
                      service: _service,
                      cardColor: card,
                      inkColor: ink,
                      onRefresh: _load,
                      onError: _toast,
                    ),
                  ],
                ),
              );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel Administrativo'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: body,
    );
  }
}

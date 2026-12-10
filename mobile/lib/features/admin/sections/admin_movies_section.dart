import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/form_validators.dart';
import '../../../services/cinema_features_service.dart';

class AdminMoviesSection extends StatefulWidget {
  final List<Map<String, dynamic>> movies;
  final CinemaFeaturesService service;
  final Color cardColor;
  final Color inkColor;
  final VoidCallback onRefresh;
  final void Function(Object error) onError;

  const AdminMoviesSection({
    super.key,
    required this.movies,
    required this.service,
    required this.cardColor,
    required this.inkColor,
    required this.onRefresh,
    required this.onError,
  });

  @override
  State<AdminMoviesSection> createState() => _AdminMoviesSectionState();
}

class _AdminMoviesSectionState extends State<AdminMoviesSection> {
  final _formKey = GlobalKey<FormState>();
  final _idCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _posterCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  String _mediaType = 'movie';

  @override
  void dispose() {
    for (final c in [_idCtrl, _titleCtrl, _posterCtrl, _dateCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await widget.service.createManagedMovie(
        tmdbId: int.parse(_idCtrl.text.trim()),
        mediaType: _mediaType,
        title: _titleCtrl.text.trim(),
        posterPath: _posterCtrl.text.trim(),
        releaseDate: _dateCtrl.text.trim(),
      );
      _idCtrl.clear();
      _titleCtrl.clear();
      _posterCtrl.clear();
      _dateCtrl.clear();
      widget.onRefresh();
    } catch (e) {
      widget.onError(e);
    }
  }

  int? _id(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Catálogo administrado (${widget.movies.length})',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Añade títulos usando el ID TMDB. Los títulos activos quedan publicados en la API.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _idCtrl,
            keyboardType: TextInputType.number,
            validator: (v) =>
                FormValidators.positiveInt(v, min: 1, label: 'ID de TMDB'),
            decoration: const InputDecoration(
              labelText: 'ID de TMDB',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _mediaType,
            decoration: const InputDecoration(
              labelText: 'Tipo',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: const [
              DropdownMenuItem(value: 'movie', child: Text('Película')),
              DropdownMenuItem(value: 'tv', child: Text('Serie')),
            ],
            onChanged: (v) => setState(() => _mediaType = v ?? 'movie'),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _titleCtrl,
            validator: (v) =>
                FormValidators.requiredText(v, min: 1, max: 200, label: 'Título'),
            decoration: const InputDecoration(
              labelText: 'Título',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _posterCtrl,
            decoration: const InputDecoration(
              labelText: 'Ruta del póster (opcional)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _dateCtrl,
            validator: (v) => FormValidators.isoDate(v, required: false),
            decoration: const InputDecoration(
              labelText: 'Estreno (YYYY-MM-DD, opcional)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.add),
            label: const Text('Añadir título al catálogo'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
          ),
          const SizedBox(height: 8),
          for (final movie in widget.movies)
            Card(
              color: widget.cardColor,
              child: SwitchListTile(
                value: movie['active'] == true || movie['active'] == 1,
                title: Text(
                  '${movie['title'] ?? ''}',
                  style: TextStyle(color: widget.inkColor),
                ),
                subtitle: Text(
                  'TMDB ${movie['tmdbId'] ?? movie['tmdb_id']} · ${movie['mediaType'] ?? movie['media_type']} · ${movie['releaseDate'] ?? movie['release_date'] ?? 'Sin fecha'}',
                  style: TextStyle(
                    color: widget.inkColor.withValues(alpha: .7),
                    fontSize: 12,
                  ),
                ),
                secondary: IconButton(
                  tooltip: 'Eliminar del catálogo',
                  icon: const Icon(Icons.delete_outline, color: AppColors.accent),
                  onPressed: () async {
                    try {
                      await widget.service.deleteManagedMovie(_id(movie['id'])!);
                      widget.onRefresh();
                    } catch (e) {
                      widget.onError(e);
                    }
                  },
                ),
                onChanged: (active) async {
                  try {
                    await widget.service.updateManagedMovie(movie, active: active);
                    widget.onRefresh();
                  } catch (e) {
                    widget.onError(e);
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

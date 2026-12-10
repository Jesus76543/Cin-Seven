import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/form_validators.dart';
import '../../../services/cinema_features_service.dart';

class AdminScreeningsSection extends StatefulWidget {
  final List<Map<String, dynamic>> cinemas;
  final List<Map<String, dynamic>> screenings;
  final CinemaFeaturesService service;
  final Color cardColor;
  final Color inkColor;
  final VoidCallback onRefresh;
  final void Function(Object error) onError;

  const AdminScreeningsSection({
    super.key,
    required this.cinemas,
    required this.screenings,
    required this.service,
    required this.cardColor,
    required this.inkColor,
    required this.onRefresh,
    required this.onError,
  });

  @override
  State<AdminScreeningsSection> createState() => _AdminScreeningsSectionState();
}

class _AdminScreeningsSectionState extends State<AdminScreeningsSection> {
  final _formKey = GlobalKey<FormState>();
  final _movieIdCtrl = TextEditingController();
  final _movieTitleCtrl = TextEditingController();
  final _posterCtrl = TextEditingController();
  final _dateCtrl = TextEditingController(text: '2026-12-25');
  final _timeCtrl = TextEditingController(text: '19:00');
  final _priceCtrl = TextEditingController(text: '180');
  int? _cinemaId;
  int? _hallId;

  static int? _id(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');

  List<Map<String, dynamic>> get _selectedHalls {
    final cinema = widget.cinemas.where((c) => _id(c['id']) == _cinemaId).firstOrNull;
    return (cinema?['halls'] as List? ?? const [])
        .whereType<Map>()
        .map((h) => Map<String, dynamic>.from(h))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _syncDefaults();
  }

  @override
  void didUpdateWidget(covariant AdminScreeningsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncDefaults();
  }

  void _syncDefaults() {
    _cinemaId ??= _id(widget.cinemas.firstOrNull?['id']);
    final halls = _selectedHalls;
    if (_hallId == null || !halls.any((h) => _id(h['id']) == _hallId)) {
      _hallId = _id(halls.firstOrNull?['id']);
    }
  }

  @override
  void dispose() {
    for (final c in [
      _movieIdCtrl,
      _movieTitleCtrl,
      _posterCtrl,
      _dateCtrl,
      _timeCtrl,
      _priceCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_cinemaId == null || _hallId == null) return;
    if (!_formKey.currentState!.validate()) return;
    try {
      await widget.service.createScreening(
        cinemaId: _cinemaId!,
        hallId: _hallId!,
        movieId: int.parse(_movieIdCtrl.text.trim()),
        movieTitle: _movieTitleCtrl.text.trim(),
        screeningDate: _dateCtrl.text.trim(),
        screeningTime: _timeCtrl.text.trim(),
        price: int.parse(_priceCtrl.text.trim()),
        posterPath: _posterCtrl.text.trim(),
      );
      _movieIdCtrl.clear();
      _movieTitleCtrl.clear();
      _posterCtrl.clear();
      widget.onRefresh();
    } catch (e) {
      widget.onError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Programar película / función',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Añade una función asociada a un título de TMDB.',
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
            items: widget.cinemas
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
          TextFormField(
            controller: _movieIdCtrl,
            keyboardType: TextInputType.number,
            validator: (v) =>
                FormValidators.positiveInt(v, min: 1, label: 'ID de TMDB'),
            decoration: const InputDecoration(
              labelText: 'ID de película TMDB',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _movieTitleCtrl,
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
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _dateCtrl,
                  validator: FormValidators.isoDate,
                  decoration: const InputDecoration(
                    labelText: 'Fecha (YYYY-MM-DD)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: _timeCtrl,
                  validator: FormValidators.time24h,
                  decoration: const InputDecoration(
                    labelText: 'Hora (HH:MM)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _priceCtrl,
            keyboardType: TextInputType.number,
            validator: (v) =>
                FormValidators.positiveInt(v, min: 0, max: 100000, label: 'Precio'),
            decoration: const InputDecoration(
              labelText: 'Precio MXN',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.add),
            label: const Text('Publicar función'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
          ),
          const SizedBox(height: 16),
          Text(
            'Funciones publicadas (${widget.screenings.length})',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final s in widget.screenings)
            Card(
              color: widget.cardColor,
              child: ListTile(
                title: Text('${s['movieTitle']}', style: TextStyle(color: widget.inkColor)),
                subtitle: Text(
                  '${s['screeningDate']} · ${s['screeningTime']} · \$${s['price']} · ${((s['hall'] as Map?)?['name']) ?? ''}',
                  style: TextStyle(color: widget.inkColor.withValues(alpha: .7), fontSize: 12),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.accent),
                  onPressed: () async {
                    try {
                      await widget.service.deleteScreening(_id(s['id'])!);
                      widget.onRefresh();
                    } catch (e) {
                      widget.onError(e);
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

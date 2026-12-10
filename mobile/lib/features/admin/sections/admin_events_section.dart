import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/form_validators.dart';
import '../../../services/cinema_features_service.dart';

class AdminEventsSection extends StatefulWidget {
  final List<CinematicEventItem> events;
  final CinemaFeaturesService service;
  final Color cardColor;
  final Color inkColor;
  final VoidCallback onRefresh;
  final void Function(Object error) onError;

  const AdminEventsSection({
    super.key,
    required this.events,
    required this.service,
    required this.cardColor,
    required this.inkColor,
    required this.onRefresh,
    required this.onError,
  });

  @override
  State<AdminEventsSection> createState() => _AdminEventsSectionState();
}

class _AdminEventsSectionState extends State<AdminEventsSection> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _catCtrl = TextEditingController(text: 'Maratón');
  final _descCtrl = TextEditingController();
  final _dateCtrl = TextEditingController(text: '2026-12-25');
  final _venueCtrl = TextEditingController(text: 'CIN SEVEN · Reforma');
  final _priceCtrl = TextEditingController(text: '180');

  @override
  void dispose() {
    for (final c in [
      _titleCtrl,
      _catCtrl,
      _descCtrl,
      _dateCtrl,
      _venueCtrl,
      _priceCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await widget.service.createAdminEvent(
        title: _titleCtrl.text.trim(),
        category: _catCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        eventDate: _dateCtrl.text.trim(),
        venueName: _venueCtrl.text.trim(),
        price: int.parse(_priceCtrl.text.trim()),
      );
      _titleCtrl.clear();
      _descCtrl.clear();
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
            'Eventos (${widget.events.length})',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _titleCtrl,
            validator: (v) =>
                FormValidators.requiredText(v, min: 3, max: 160, label: 'Título'),
            decoration: const InputDecoration(
              labelText: 'Título del evento',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _catCtrl,
            validator: (v) =>
                FormValidators.requiredText(v, min: 2, max: 60, label: 'Categoría'),
            decoration: const InputDecoration(
              labelText: 'Categoría',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _descCtrl,
            validator: (v) => FormValidators.requiredText(
              v,
              min: 5,
              max: 1000,
              label: 'Descripción',
            ),
            decoration: const InputDecoration(
              labelText: 'Descripción',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _venueCtrl,
            validator: (v) =>
                FormValidators.requiredText(v, min: 2, max: 120, label: 'Sede'),
            decoration: const InputDecoration(
              labelText: 'Sede',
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
                  controller: _priceCtrl,
                  keyboardType: TextInputType.number,
                  validator: (v) => FormValidators.positiveInt(
                    v,
                    min: 0,
                    max: 10000,
                    label: 'Precio',
                  ),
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
            onPressed: _submit,
            style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
            child: const Text('Publicar evento'),
          ),
          const SizedBox(height: 8),
          for (final event in widget.events)
            Card(
              color: widget.cardColor,
              child: ListTile(
                title: Text(event.title, style: TextStyle(color: widget.inkColor)),
                subtitle: Text(
                  '${event.eventDate} · ${event.venueName} · \$${event.price}',
                  style: TextStyle(
                    color: widget.inkColor.withValues(alpha: .7),
                    fontSize: 12,
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.accent),
                  onPressed: () async {
                    try {
                      await widget.service.deleteAdminEvent(event.id);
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

import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/form_validators.dart';
import '../../../services/cinema_features_service.dart';

class AdminHallsSection extends StatefulWidget {
  final List<Map<String, dynamic>> cinemas;
  final CinemaFeaturesService service;
  final VoidCallback onRefresh;
  final void Function(Object error) onError;

  const AdminHallsSection({
    super.key,
    required this.cinemas,
    required this.service,
    required this.onRefresh,
    required this.onError,
  });

  @override
  State<AdminHallsSection> createState() => _AdminHallsSectionState();
}

class _AdminHallsSectionState extends State<AdminHallsSection> {
  final _formKey = GlobalKey<FormState>();
  final _slugCtrl = TextEditingController(text: 'sala-nueva');
  final _nameCtrl = TextEditingController(text: 'Sala nueva');
  final _formatCtrl = TextEditingController(text: '2D · Español');
  final _timesCtrl = TextEditingController(text: '13:00, 16:00, 19:00');
  final _priceCtrl = TextEditingController(text: '100');
  final _surchargeCtrl = TextEditingController(text: '25');
  int? _cinemaId;

  static int? _id(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');

  @override
  void initState() {
    super.initState();
    _cinemaId = _id(widget.cinemas.firstOrNull?['id']);
  }

  @override
  void didUpdateWidget(covariant AdminHallsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    _cinemaId ??= _id(widget.cinemas.firstOrNull?['id']);
  }

  @override
  void dispose() {
    for (final c in [
      _slugCtrl,
      _nameCtrl,
      _formatCtrl,
      _timesCtrl,
      _priceCtrl,
      _surchargeCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _createHall() async {
    if (_cinemaId == null) return;
    if (!_formKey.currentState!.validate()) return;
    try {
      await widget.service.createHall(
        cinemaId: _cinemaId!,
        slug: _slugCtrl.text.trim(),
        name: _nameCtrl.text.trim(),
        format: _formatCtrl.text.trim(),
        price: int.parse(_priceCtrl.text.trim()),
        premiumSurcharge: int.parse(_surchargeCtrl.text.trim()),
        times: _timesCtrl.text
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList(),
      );
      _slugCtrl.text = 'sala-nueva';
      _nameCtrl.text = 'Sala nueva';
      widget.onRefresh();
    } catch (e) {
      widget.onError(e);
    }
  }

  Future<void> _editHall(Map<String, dynamic> hall) async {
    final id = _id(hall['id']);
    if (id == null) return;
    final editKey = GlobalKey<FormState>();
    final name = TextEditingController(text: '${hall['name'] ?? ''}');
    final format = TextEditingController(text: '${hall['format'] ?? ''}');
    final price = TextEditingController(text: '${hall['price'] ?? 100}');
    final surcharge = TextEditingController(
      text: '${hall['premiumSurcharge'] ?? 0}',
    );
    final times = TextEditingController(
      text: ((hall['times'] as List?) ?? const []).join(', '),
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Editar ${hall['name'] ?? 'sala'}'),
        content: SingleChildScrollView(
          child: Form(
            key: editKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  validator: (v) =>
                      FormValidators.requiredText(v, min: 2, max: 100, label: 'Nombre'),
                  decoration: const InputDecoration(labelText: 'Nombre'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: format,
                  validator: (v) =>
                      FormValidators.requiredText(v, min: 2, max: 120, label: 'Formato'),
                  decoration: const InputDecoration(labelText: 'Formato'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  validator: (v) =>
                      FormValidators.positiveInt(v, min: 0, max: 100000, label: 'Precio'),
                  decoration: const InputDecoration(labelText: 'Precio MXN'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: surcharge,
                  keyboardType: TextInputType.number,
                  validator: (v) => FormValidators.positiveInt(
                    v,
                    min: 0,
                    max: 100000,
                    label: 'Recargo',
                  ),
                  decoration: const InputDecoration(labelText: 'Recargo premium'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: times,
                  validator: FormValidators.timesList,
                  decoration: const InputDecoration(
                    labelText: 'Horarios (HH:MM separados por coma)',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (editKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await widget.service.updateHall(
          id: id,
          name: name.text.trim(),
          format: format.text.trim(),
          price: int.parse(price.text.trim()),
          premiumSurcharge: int.parse(surcharge.text.trim()),
          times: times.text
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList(),
        );
        widget.onRefresh();
      } catch (e) {
        widget.onError(e);
      }
    }
    for (final c in [name, format, price, surcharge, times]) {
      c.dispose();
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
            'Salas y horarios',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final cinema in widget.cinemas)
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
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.accent,
                          ),
                          onPressed: () async {
                            try {
                              await widget.service.deleteHall(_id(h['id'])!);
                              widget.onRefresh();
                            } catch (e) {
                              widget.onError(e);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 10),
          DropdownButtonFormField<int>(
            initialValue: _cinemaId,
            decoration: const InputDecoration(
              labelText: 'Complejo',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: widget.cinemas
                .map((c) => DropdownMenuItem(value: _id(c['id']), child: Text('${c['name']}')))
                .toList(),
            onChanged: (v) => setState(() => _cinemaId = v),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _slugCtrl,
            validator: FormValidators.slug,
            decoration: const InputDecoration(
              labelText: 'Identificador nuevo (minúsculas y guiones)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _nameCtrl,
            validator: (v) =>
                FormValidators.requiredText(v, min: 2, max: 100, label: 'Nombre'),
            decoration: const InputDecoration(
              labelText: 'Nombre de la sala',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _formatCtrl,
            validator: (v) =>
                FormValidators.requiredText(v, min: 2, max: 120, label: 'Formato'),
            decoration: const InputDecoration(
              labelText: 'Formato / idioma',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _priceCtrl,
                  keyboardType: TextInputType.number,
                  validator: (v) => FormValidators.positiveInt(
                    v,
                    min: 0,
                    max: 100000,
                    label: 'Precio',
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Precio',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: _surchargeCtrl,
                  keyboardType: TextInputType.number,
                  validator: (v) => FormValidators.positiveInt(
                    v,
                    min: 0,
                    max: 100000,
                    label: 'Recargo',
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Recargo',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _timesCtrl,
            validator: FormValidators.timesList,
            decoration: const InputDecoration(
              labelText: 'Horarios (HH:MM separados por coma)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _createHall,
            icon: const Icon(Icons.add),
            label: const Text('Crear sala'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
          ),
        ],
      ),
    );
  }
}

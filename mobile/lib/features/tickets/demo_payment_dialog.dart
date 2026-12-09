import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/cinema_loader.dart';

class DemoPaymentDialog extends StatefulWidget {
  final String movieTitle;
  final int total;
  final String customerEmail;
  final String customerName;

  const DemoPaymentDialog({
    super.key,
    required this.movieTitle,
    required this.total,
    required this.customerEmail,
    required this.customerName,
  });

  @override
  State<DemoPaymentDialog> createState() => _DemoPaymentDialogState();
}

class _DemoPaymentDialogState extends State<DemoPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _cardController = TextEditingController(text: '4242 4242 4242 4242');
  final _expiryController = TextEditingController(text: '12/30');
  final _cvvController = TextEditingController(text: '123');

  String _error = '';
  bool _processing = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.customerName);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _nameController.dispose();
    _cardController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final digits = _cardController.text.replaceAll(RegExp(r'\D'), '');
    if (digits != '4242424242424242') {
      setState(() => _error = 'Usa la tarjeta de prueba precargada.');
      return;
    }
    setState(() {
      _error = '';
      _processing = true;
    });
    _timer = Timer(const Duration(milliseconds: 800), () {
      if (mounted) Navigator.of(context).pop(true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogBg = isDark ? const Color(0xFF141219) : const Color(0xFFFBFAFF);
    final boxBg = isDark
        ? Colors.white.withValues(alpha: 0.05)
        : const Color(0xFFF3EFF6);
    final boxBorder = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.lightBorder;
    final ink = isDark ? Colors.white : AppColors.lightText;
    final muted = isDark ? const Color(0xFFAAA4B0) : AppColors.lightMuted;

    return Dialog(
      backgroundColor: dialogBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.accent.withValues(alpha: 0.3)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.confirmation_number_outlined,
                    size: 15,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'CIN SEVEN · PAGO DE PRUEBA',
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: Icon(Icons.close, size: 20, color: muted),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Finaliza tu compra',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(color: ink),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.movieTitle} · Cuenta: ${widget.customerEmail}',
                style: TextStyle(color: muted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: boxBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: boxBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Boletos seleccionados',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    Text(
                      '\$${widget.total} MXN',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Titular',
                    hintText: 'Nombre del titular',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _cardController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Tarjeta de prueba',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _expiryController,
                        decoration: const InputDecoration(
                          labelText: 'Vencimiento',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: (v) => RegExp(r'^(0[1-9]|1[0-2])/[0-9]{2}$')
                                .hasMatch(v?.trim() ?? '')
                            ? null
                            : 'MM/AA',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _cvvController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'CVV',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: (v) =>
                            RegExp(r'^[0-9]{3,4}$').hasMatch(v?.trim() ?? '')
                                ? null
                                : '3–4 dígitos',
                      ),
                    ),
                  ],
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error,
                    style: const TextStyle(
                      color: Color(0xFFFF8882),
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pago de prueba · no se procesa ningún cargo',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Tarjeta de prueba: 4242 4242 4242 4242 · No uses una tarjeta real. Los datos de la tarjeta no se envían ni guardan.',
                        style: TextStyle(
                          color: Color(0xFFA49DA9),
                          fontSize: 10,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                CinemaPressable(
                  onTap: _processing ? null : _submit,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _processing
                          ? AppColors.accent.withValues(alpha: 0.7)
                          : AppColors.accent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: _processing
                        ? const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CinemaFilmReelLoader(
                                size: 18,
                                color: Colors.white,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Procesando…',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            'Pagar \$${widget.total} MXN',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
  }
}

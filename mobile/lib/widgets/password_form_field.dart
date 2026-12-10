import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/validation/form_validators.dart';

/// Campo de contraseña reutilizable con botón para mostrar/ocultar texto
/// y medidor opcional de fortaleza en tiempo real.
class PasswordFormField extends StatefulWidget {
  final TextEditingController controller;
  final String labelText;
  final String? hintText;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final ValueChanged<String>? onChanged;
  final TextInputType keyboardType;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final bool isDense;
  final bool showStrengthMeter;

  const PasswordFormField({
    super.key,
    required this.controller,
    required this.labelText,
    this.hintText,
    this.validator,
    this.textInputAction,
    this.onFieldSubmitted,
    this.onChanged,
    this.keyboardType = TextInputType.visiblePassword,
    this.maxLength,
    this.inputFormatters,
    this.autofillHints,
    this.isDense = false,
    this.showStrengthMeter = false,
  });

  @override
  State<PasswordFormField> createState() => _PasswordFormFieldState();
}

class _PasswordFormFieldState extends State<PasswordFormField> {
  bool _obscured = true;
  String _currentValue = '';

  @override
  void initState() {
    super.initState();
    _currentValue = widget.controller.text;
  }

  @override
  Widget build(BuildContext context) {
    final strength = widget.showStrengthMeter
        ? FormValidators.passwordStrength(_currentValue)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextFormField(
          controller: widget.controller,
          obscureText: _obscured,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          maxLength: widget.maxLength,
          inputFormatters: widget.inputFormatters,
          autofillHints: widget.autofillHints,
          onFieldSubmitted: widget.onFieldSubmitted,
          onChanged: (val) {
            if (widget.showStrengthMeter) {
              setState(() => _currentValue = val);
            }
            widget.onChanged?.call(val);
          },
          validator: widget.validator,
          decoration: InputDecoration(
            labelText: widget.labelText,
            hintText: widget.hintText,
            counterText: '',
            isDense: widget.isDense,
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscured = !_obscured),
              tooltip:
                  _obscured ? 'Mostrar contraseña' : 'Ocultar contraseña',
              icon: Icon(
                _obscured
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
              ),
            ),
          ),
        ),
        if (strength != null && _currentValue.isNotEmpty) ...[
          const SizedBox(height: 6),
          _PasswordStrengthMeter(strength: strength),
        ],
      ],
    );
  }
}

class _PasswordStrengthMeter extends StatelessWidget {
  final PasswordStrength strength;

  const _PasswordStrengthMeter({required this.strength});

  @override
  Widget build(BuildContext context) {
    final (activeBars, color, label) = switch (strength) {
      PasswordStrength.weak => (1, const Color(0xFFEF4444), 'Seguridad débil'),
      PasswordStrength.medium => (
          2,
          const Color(0xFFF59E0B),
          'Seguridad media'
        ),
      PasswordStrength.strong => (
          3,
          const Color(0xFF10B981),
          'Contraseña segura'
        ),
    };

    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 4,
              decoration: BoxDecoration(
                color: i < activeBars
                    ? color
                    : Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          if (i < 2) const SizedBox(width: 4),
        ],
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

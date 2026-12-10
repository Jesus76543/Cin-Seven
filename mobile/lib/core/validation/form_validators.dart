/// Niveles de fortaleza de contraseña evaluados en registro.
enum PasswordStrength { weak, medium, strong }

/// Validadores centralizados para todos los formularios de CIN SEVEN.
class FormValidators {
  FormValidators._();

  static final RegExp _emailRegex = RegExp(
    r'^[\w.+\-]+@[\w\-]+(?:\.[\w\-]+)+$',
  );
  static final RegExp _slugRegex = RegExp(r'^[a-z0-9-]+$');
  static final RegExp _isoDateRegex = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
  static final RegExp _timeRegex = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');
  static final RegExp _cardholderRegex = RegExp(
    r"^[A-Za-zÁÉÍÓÚáéíóúÑñÜü\s'.-]+$",
  );

  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Ingresa tu correo electrónico.';
    if (v.length > 191) return 'El correo es demasiado largo.';
    if (!_emailRegex.hasMatch(v)) {
      return 'Ingresa un correo válido (ej. usuario@cinseven.app).';
    }
    return null;
  }

  static String? displayName(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Ingresa el nombre del perfil.';
    if (v.length < 2 || v.length > 40) {
      return 'Usa entre 2 y 40 caracteres.';
    }
    return null;
  }

  static String? loginPassword(String? value) {
    if ((value ?? '').isEmpty) return 'Ingresa tu contraseña.';
    return null;
  }

  static String? strongPassword(String? value) {
    final v = value ?? '';
    if (v.length < 8) {
      return 'Mínimo 8 caracteres.';
    }
    if (!RegExp(r'[A-Z]').hasMatch(v)) {
      return 'Incluye al menos una letra mayúscula.';
    }
    if (!RegExp(r'[a-z]').hasMatch(v)) {
      return 'Incluye al menos una letra minúscula.';
    }
    if (!RegExp(r'[0-9]').hasMatch(v)) {
      return 'Incluye al menos un número.';
    }
    return null;
  }

  static PasswordStrength passwordStrength(String value) {
    if (value.isEmpty) return PasswordStrength.weak;
    var score = 0;
    if (value.length >= 8) score++;
    if (value.length >= 12) score++;
    if (RegExp(r'[A-Z]').hasMatch(value) && RegExp(r'[a-z]').hasMatch(value)) {
      score++;
    }
    if (RegExp(r'[0-9]').hasMatch(value)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(value)) score++;

    if (score >= 4 && value.length >= 8) return PasswordStrength.strong;
    if (score >= 2 && value.length >= 6) return PasswordStrength.medium;
    return PasswordStrength.weak;
  }

  static String? confirmPassword(String? value, String original) {
    final v = value ?? '';
    if (v.isEmpty) return 'Confirma tu contraseña.';
    if (v != original) return 'Las contraseñas no coinciden.';
    return null;
  }

  static String? cardholderName(String? value) {
    final v = (value ?? '').trim();
    if (v.length < 3) return 'Ingresa el nombre del titular.';
    if (!_cardholderRegex.hasMatch(v)) {
      return 'Usa solo letras y espacios en el nombre.';
    }
    return null;
  }

  static String? cardNumber(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length != 16) {
      return 'Ingresa los 16 dígitos de tu tarjeta.';
    }
    return null;
  }

  static String? cardExpiry(String? value, {DateTime? now}) {
    final v = (value ?? '').trim();
    final parts = v.split('/');
    if (parts.length != 2) return 'Usa formato MM/AA.';
    final month = int.tryParse(parts[0]);
    final yearShort = int.tryParse(parts[1]);
    if (month == null || yearShort == null || parts[1].length != 2) {
      return 'Usa formato MM/AA.';
    }
    if (month < 1 || month > 12) return 'Mes inválido (01 a 12).';

    final ref = now ?? DateTime.now();
    final fullYear = 2000 + yearShort;
    final expDate = DateTime(fullYear, month + 1, 0, 23, 59, 59);
    if (expDate.isBefore(ref)) {
      return 'La tarjeta está vencida.';
    }
    return null;
  }

  static String? cardCvv(String? value) {
    final digits = (value ?? '').trim();
    if (!RegExp(r'^\d{3,4}$').hasMatch(digits)) {
      return 'CVV de 3 o 4 dígitos.';
    }
    return null;
  }

  static String? isoDate(String? value, {bool required = true}) {
    final v = (value ?? '').trim();
    if (v.isEmpty) {
      return required ? 'Ingresa la fecha (YYYY-MM-DD).' : null;
    }
    final match = _isoDateRegex.firstMatch(v);
    if (match == null) return 'Usa formato YYYY-MM-DD.';
    final y = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    final d = int.parse(match.group(3)!);
    final parsed = DateTime(y, m, d);
    if (parsed.year != y || parsed.month != m || parsed.day != d) {
      return 'Fecha de calendario inválida.';
    }
    return null;
  }

  static String? time24h(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Ingresa la hora (HH:MM).';
    if (!_timeRegex.hasMatch(v)) return 'Usa formato 24h HH:MM (ej. 19:30).';
    return null;
  }

  static String? timesList(String? value) {
    final items = (value ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (items.isEmpty) return 'Agrega al menos un horario (ej. 13:00, 16:00).';
    for (final item in items) {
      if (!_timeRegex.hasMatch(item)) {
        return 'Horario inválido: "$item" (usa HH:MM).';
      }
    }
    return null;
  }

  static String? positiveInt(
    String? value, {
    int min = 0,
    int max = 100000,
    String label = 'Este valor',
  }) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return '$label es obligatorio.';
    final n = int.tryParse(v);
    if (n == null) return '$label debe ser un número entero.';
    if (n < min || n > max) {
      return '$label debe estar entre $min y $max.';
    }
    return null;
  }

  static String? slug(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Ingresa un identificador.';
    if (v.length > 60) return 'Máximo 60 caracteres.';
    if (!_slugRegex.hasMatch(v)) {
      return 'Usa solo minúsculas, números y guiones (ej. sala-imax).';
    }
    return null;
  }

  static String? ticketCode(String? value) {
    var v = (value ?? '').trim().toUpperCase();
    if (v.startsWith('CIN7:')) v = v.substring(5).trim();
    if (v.length < 3) return 'Ingresa un código de boleto válido (ej. CS123ABC).';
    return null;
  }

  static String? reviewComment(String? value) {
    final v = (value ?? '').trim();
    if (v.length < 3) return 'Escribe al menos 3 caracteres.';
    if (v.length > 500) return 'Máximo 500 caracteres.';
    return null;
  }

  static String? requiredText(
    String? value, {
    int min = 1,
    int max = 200,
    String label = 'Este campo',
  }) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return '$label es obligatorio.';
    if (v.length < min) return '$label debe tener al menos $min caracteres.';
    if (v.length > max) return '$label no puede exceder $max caracteres.';
    return null;
  }
}

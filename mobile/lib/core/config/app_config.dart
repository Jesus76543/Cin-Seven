import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Configuración global de red, imágenes TMDB y credenciales de CIN SEVEN.
class AppConfig {
  static const String _envApiUrl = String.fromEnvironment('API_URL');
  static const String _envLanHost = String.fromEnvironment(
    'API_LAN_HOST',
    defaultValue: '192.168.100.65',
  );
  static const String apiClientKey = String.fromEnvironment(
    'API_CLIENT_KEY',
    defaultValue:
        '689bf1fd4a01b8c0264b91a8e25f25865bc6ea85ed080cc1da08843a3bf362ae',
  );
  static const String googleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
  );

  static String get defaultApiUrl {
    if (_envApiUrl.isNotEmpty) {
      return _normalizeApiUrl(_envApiUrl);
    }
    if (kIsWeb) {
      return 'http://localhost:3001/api';
    }
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:3001/api';
    }
    return 'http://localhost:3001/api';
  }

  /// Lista ordenada de posibles endpoints para conectar automáticamente desde
  /// emuladores o teléfonos físicos en la misma red sin exponer IPs al usuario.
  static List<String> get candidateApiUrls {
    final candidates = <String>[];
    void addUnique(String raw) {
      if (raw.trim().isEmpty) return;
      final normalized = _normalizeApiUrl(raw);
      if (!candidates.contains(normalized)) candidates.add(normalized);
    }

    if (_envApiUrl.isNotEmpty) {
      addUnique(_envApiUrl);
    }
    addUnique(defaultApiUrl);
    if (!kIsWeb) {
      if (_envLanHost.isNotEmpty) {
        addUnique('http://$_envLanHost:3001/api');
      }
      if (Platform.isAndroid) {
        addUnique('http://10.0.2.2:3001/api');
      }
      addUnique('http://localhost:3001/api');
    }
    return candidates;
  }

  static String normalizeApiUrl(String raw) => _normalizeApiUrl(raw);

  static String _normalizeApiUrl(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) return defaultApiUrl;
    return trimmed.endsWith('/api') ? trimmed : '$trimmed/api';
  }

  static String tmdbImageUrl(String? path, {String size = 'w500'}) {
    if (path == null || path.isEmpty) return '';
    return 'https://image.tmdb.org/t/p/$size$path';
  }
}

import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistencia local para token de sesión, tema, boletos de prueba y URL de API.
class LocalStorage {
  static const _tokenKey = 'cin-seven-session';
  static const _themeKey = 'cin-seven-theme';
  static const _ticketsKeyPrefix = 'cin-seven-demo-tickets-';
  static const _apiUrlKey = 'cin-seven-api-url';

  final FlutterSecureStorage _secureStorage;
  SharedPreferences? _prefs;

  LocalStorage({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<String?> getSessionToken() async {
    try {
      final token = await _secureStorage.read(key: _tokenKey);
      if (token != null && token.isNotEmpty) return token;
    } catch (_) {
      // Respaldo para entornos sin almacenamiento seguro nativo.
    }
    final prefs = await _getPrefs();
    return prefs.getString(_tokenKey);
  }

  Future<void> setSessionToken(String? token) async {
    try {
      if (token == null || token.isEmpty) {
        await _secureStorage.delete(key: _tokenKey);
      } else {
        await _secureStorage.write(key: _tokenKey, value: token);
      }
    } catch (_) {}
    final prefs = await _getPrefs();
    if (token == null || token.isEmpty) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, token);
    }
  }

  Future<bool> isLightTheme() async {
    final prefs = await _getPrefs();
    return prefs.getString(_themeKey) == 'light';
  }

  Future<void> setThemeLight(bool isLight) async {
    final prefs = await _getPrefs();
    await prefs.setString(_themeKey, isLight ? 'light' : 'dark');
  }

  Future<String?> getApiUrl() async {
    final prefs = await _getPrefs();
    return prefs.getString(_apiUrlKey);
  }

  Future<void> setApiUrl(String? url) async {
    final prefs = await _getPrefs();
    if (url == null || url.trim().isEmpty) {
      await prefs.remove(_apiUrlKey);
    } else {
      await prefs.setString(_apiUrlKey, url.trim());
    }
  }

  String _ticketCacheKey(String email) =>
      '$_ticketsKeyPrefix${Uri.encodeComponent(email.trim().toLowerCase())}';

  Future<List<Map<String, dynamic>>> getDemoTickets(String email) async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_ticketCacheKey(email));
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveDemoTickets(String email, List<Map<String, dynamic>> tickets) async {
    final prefs = await _getPrefs();
    await prefs.setString(_ticketCacheKey(email), jsonEncode(tickets));
  }
}

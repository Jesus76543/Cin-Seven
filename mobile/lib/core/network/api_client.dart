import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../storage/local_storage.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic data;

  ApiException(this.message, [this.statusCode, this.data]);

  @override
  String toString() => message;
}

/// Cliente HTTP para la API de CIN SEVEN con firma HMAC-SHA256, Bearer JWT
/// y reconexión automática entre emulador y dispositivos físicos en red local.
class ApiClient {
  final http.Client _client;
  final LocalStorage storage;
  String _baseUrl;
  bool _resolvedHost = false;

  ApiClient({
    http.Client? client,
    required this.storage,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? AppConfig.defaultApiUrl;

  String get baseUrl => _baseUrl;

  void setBaseUrl(String url) {
    _baseUrl = AppConfig.normalizeApiUrl(url);
    _resolvedHost = true;
  }

  Uri _buildUri(String base, String path, [Map<String, String>? queryParams]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$base$cleanPath');
    if (queryParams == null || queryParams.isEmpty) return uri;
    final filtered = <String, String>{};
    for (final entry in queryParams.entries) {
      if (entry.value.isNotEmpty) filtered[entry.key] = entry.value;
    }
    return uri.replace(queryParameters: filtered);
  }

  Map<String, String> _signatureHeaders(String method, Uri uri) {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final payload = 'mobile:$timestamp:${method.toUpperCase()}:${uri.path}';
    final hmac = Hmac(sha256, utf8.encode(AppConfig.apiClientKey));
    final signature = hmac.convert(utf8.encode(payload)).toString();
    return {
      'X-CinSeven-Client': 'mobile',
      'X-CinSeven-Timestamp': timestamp,
      'X-CinSeven-Signature': signature,
    };
  }

  Future<Map<String, String>> _headers({
    required String method,
    required Uri uri,
    bool hasBody = false,
  }) async {
    final token = await storage.getSessionToken();
    return {
      ..._signatureHeaders(method, uri),
      if (hasBody) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> get(String path, {Map<String, String>? queryParams}) =>
      _send('GET', path, queryParams: queryParams);

  Future<dynamic> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<dynamic> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<bool> checkHealth() async {
    try {
      final data = await get('/health');
      return data is Map && data['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }

  Future<http.Response> _dispatch(
    String method,
    Uri uri,
    Map<String, String> headers,
    String? encodedBody, {
    Duration timeout = const Duration(seconds: 12),
  }) {
    final future = switch (method) {
      'POST' => _client.post(uri, headers: headers, body: encodedBody),
      'PUT' => _client.put(uri, headers: headers, body: encodedBody),
      'DELETE' => _client.delete(uri, headers: headers),
      _ => _client.get(uri, headers: headers),
    };
    return future.timeout(timeout);
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? queryParams,
    Object? body,
  }) async {
    final encoded = body != null ? jsonEncode(body) : null;
    final candidates = _resolvedHost
        ? [_baseUrl]
        : [
            _baseUrl,
            ...AppConfig.candidateApiUrls.where((url) => url != _baseUrl),
          ];

    http.Response? response;
    Object? lastNetworkError;

    for (var i = 0; i < candidates.length; i++) {
      final candidate = candidates[i];
      final uri = _buildUri(candidate, path, queryParams);
      final headers = await _headers(
        method: method,
        uri: uri,
        hasBody: body != null,
      );
      try {
        response = await _dispatch(
          method,
          uri,
          headers,
          encoded,
          timeout: i == 0 && candidates.length > 1
              ? const Duration(seconds: 4)
              : const Duration(seconds: 12),
        );
        _baseUrl = candidate;
        _resolvedHost = true;
        break;
      } on TimeoutException catch (err) {
        lastNetworkError = err;
      } on SocketException catch (err) {
        lastNetworkError = err;
      } on http.ClientException catch (err) {
        lastNetworkError = err;
      }
    }

    if (response == null) {
      if (lastNetworkError is TimeoutException) {
        throw ApiException(
          'La conexión con CIN SEVEN tardó demasiado. Inténtalo de nuevo en un momento.',
        );
      }
      throw ApiException(
        'No se pudo conectar con CIN SEVEN en este momento. Verifica tu conexión e inténtalo de nuevo.',
      );
    }

    if (response.statusCode == 204) return null;

    dynamic decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        decoded = null;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = (decoded is Map && decoded['message'] is String)
          ? decoded['message'] as String
          : 'No se pudo completar la solicitud (${response.statusCode}).';
      throw ApiException(message, response.statusCode, decoded);
    }
    return decoded;
  }
}

import '../core/network/api_client.dart';
import '../core/storage/local_storage.dart';
import '../models/media_item.dart';
import '../models/user.dart';

class AuthService {
  final ApiClient _api;
  final LocalStorage _storage;

  AuthService(this._api, this._storage);

  Future<String> fetchGoogleClientId() async {
    try {
      final data = await _api.get('/auth/config');
      if (data is Map && data['googleClientId'] is String) {
        return (data['googleClientId'] as String).trim();
      }
    } catch (_) {
      // Fallback a la constante de compilación
    }
    return '';
  }

  Future<bool> checkEmployeeInvitation(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || !normalized.contains('@')) return false;
    try {
      final data = await _api.get(
        '/auth/invitation-status',
        queryParams: {'email': normalized},
      );
      return data is Map && data['invitedAsEmployee'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<AuthUser> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final data = await _api.post(
      '/auth/register',
      body: {
        'email': email.trim(),
        'password': password,
        'displayName': displayName.trim(),
      },
    );
    final result = AuthResult.fromJson(Map<String, dynamic>.from(data as Map));
    await _storage.setSessionToken(result.token);
    return result.user;
  }

  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    final data = await _api.post(
      '/auth/login',
      body: {'email': email.trim(), 'password': password},
    );
    final result = AuthResult.fromJson(Map<String, dynamic>.from(data as Map));
    await _storage.setSessionToken(result.token);
    return result.user;
  }

  Future<AuthUser> loginWithGoogle(String idToken) async {
    final data = await _api.post(
      '/auth/google',
      body: {'idToken': idToken},
    );
    final result = AuthResult.fromJson(Map<String, dynamic>.from(data as Map));
    await _storage.setSessionToken(result.token);
    return result.user;
  }

  Future<AuthUser> getMe() async {
    final data = await _api.get('/auth/me');
    final userMap = Map<String, dynamic>.from((data as Map)['user'] as Map);
    return AuthUser.fromJson(userMap);
  }

  Future<AuthUser> updateProfile(String displayName, {Map<String, dynamic>? preferences}) async {
    final data = await _api.put(
      '/auth/profile',
      body: {'displayName': displayName.trim(), if (preferences != null) 'preferences': preferences},
    );
    final profile = Map<String, dynamic>.from((data as Map)['profile'] as Map);
    final current = await getMe();
    return AuthUser(
      id: current.id,
      email: current.email,
      role: current.role,
      profile: UserProfile(
        id: current.id,
        displayName: (profile['displayName'] as String?) ?? displayName,
        preferences: profile['preferences'] is Map ? Map<String, dynamic>.from(profile['preferences'] as Map) : null,
      ),
    );
  }

  Future<List<MediaItem>> getFavorites() async {
    final data = await _api.get('/auth/favorites');
    final raw = (data is Map ? data['favorites'] : null) as List? ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> addFavorite(MediaItem movie) async {
    await _api.post(
      '/auth/favorites',
      body: {
        'movieId': movie.id,
        'title': movie.displayTitle,
        'posterPath': movie.posterPath,
      },
    );
  }

  Future<void> removeFavorite(int movieId) async {
    await _api.delete('/auth/favorites/$movieId');
  }

  Future<void> signOut() async {
    try {
      await _api.post('/auth/logout');
    } catch (_) {
      // Always clear the local session, even when the API is offline.
    } finally {
      await _storage.setSessionToken(null);
    }
  }
}

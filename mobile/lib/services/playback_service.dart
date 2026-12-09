import '../core/network/api_client.dart';
import '../models/playback.dart';

class PlaybackService {
  final ApiClient _api;

  PlaybackService(this._api);

  Future<bool> isAvailable(int movieId) async {
    try {
      final data = await _api.get('/playback/$movieId/available');
      return data is Map && data['available'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<PlaybackSession> createSession(int movieId) async {
    final data = await _api.post('/playback/$movieId/session');
    return PlaybackSession.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<WatchProgress> getProgress(int movieId) async {
    final data = await _api.get('/playback/progress/$movieId');
    return WatchProgress.fromJson({
      'movieId': movieId,
      ...Map<String, dynamic>.from(data as Map),
    });
  }

  Future<void> saveProgress(
    int movieId, {
    required int positionSeconds,
    required int durationSeconds,
  }) async {
    await _api.put(
      '/playback/progress/$movieId',
      body: {
        'positionSeconds': positionSeconds,
        'durationSeconds': durationSeconds,
      },
    );
  }
}

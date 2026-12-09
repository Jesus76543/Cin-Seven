import '../core/network/api_client.dart';
import '../models/media_item.dart';

class MoviesService {
  final ApiClient _api;

  MoviesService(this._api);

  Future<List<MediaItem>> getList(
    String path, {
    int page = 1,
    String mediaType = 'movie',
    Map<String, String> params = const {},
  }) async {
    final data = await _api.get(
      path,
      queryParams: {'page': '$page', ...params},
    );
    final raw = (data is Map ? data['results'] : null) as List? ?? const [];
    return raw
        .whereType<Map>()
        .map(
          (item) => MediaItem.fromJson(
            Map<String, dynamic>.from(item),
            mediaType: mediaType,
          ),
        )
        .toList();
  }

  Future<List<Genre>> getMovieGenres() async {
    final data = await _api.get('/genres/movie');
    final raw = (data is Map ? data['genres'] : null) as List? ?? const [];
    return raw
        .whereType<Map>()
        .map((item) => Genre.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<MediaItem>> discoverMoviesByGenre(int genreId, {int page = 1}) {
    return getList(
      '/discover/movie',
      page: page,
      params: {'with_genres': '$genreId'},
    );
  }

  Future<List<MediaItem>> search(
    String query, {
    String mediaType = 'movie',
    int page = 1,
  }) {
    return getList(
      '/search/${mediaType == 'tv' ? 'tv' : 'movie'}',
      page: page,
      mediaType: mediaType,
      params: {'query': query.trim()},
    );
  }

  Future<MediaItem> getDetails(int id, {String mediaType = 'movie'}) async {
    final prefix = mediaType == 'tv' ? '/tv' : '/movie';
    final data = await _api.get('$prefix/$id');
    return MediaItem.fromJson(
      Map<String, dynamic>.from(data as Map),
      mediaType: mediaType,
    );
  }

  Future<List<MediaVideo>> getMovieVideos(int id) async {
    final data = await _api.get('/movie/$id/videos');
    final raw = (data is Map ? data['results'] : null) as List? ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => MediaVideo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<SeasonDetails> getTvSeason(int tvId, int seasonNumber) async {
    final data = await _api.get('/tv/$tvId/season/$seasonNumber');
    return SeasonDetails.fromJson(Map<String, dynamic>.from(data as Map));
  }
}

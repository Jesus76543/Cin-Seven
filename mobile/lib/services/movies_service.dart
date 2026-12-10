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
    return getGenres('movie');
  }

  Future<List<Genre>> getGenres(String mediaType) async {
    final data = await _api.get('/genres/${mediaType == 'tv' ? 'tv' : 'movie'}');
    final raw = (data is Map ? data['genres'] : null) as List? ?? const [];
    return raw
        .whereType<Map>()
        .map((item) => Genre.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<MediaItem>> discoverMoviesByGenre(int genreId, {int page = 1, String mediaType = 'movie'}) {
    return getList(
      '/discover/${mediaType == 'tv' ? 'tv' : 'movie'}',
      page: page,
      mediaType: mediaType == 'tv' ? 'tv' : 'movie',
      params: {'with_genres': '$genreId'},
    );
  }

  Future<List<MediaItem>> search(
    String query, {
    String mediaType = 'movie',
    int page = 1,
    String? year,
  }) {
    final normalizedType = mediaType == 'tv' ? 'tv' : 'movie';
    final normalizedYear = year?.trim() ?? '';
    if (query.trim().isEmpty && normalizedYear.isNotEmpty) {
      return getList(
        '/discover/$normalizedType',
        page: page,
        mediaType: normalizedType,
        params: {'year': normalizedYear},
      );
    }
    return getList(
      '/search/$normalizedType',
      page: page,
      mediaType: normalizedType,
      params: {'query': query.trim(), 'year': normalizedYear},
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

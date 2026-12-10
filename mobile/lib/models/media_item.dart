class Genre {
  final int id;
  final String name;

  const Genre({required this.id, required this.name});

  factory Genre.fromJson(Map<String, dynamic> json) {
    return Genre(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
    );
  }
}

class CastMember {
  final int id;
  final String name;
  final String? character;
  final String? profilePath;

  const CastMember({
    required this.id,
    required this.name,
    this.character,
    this.profilePath,
  });

  factory CastMember.fromJson(Map<String, dynamic> json) {
    return CastMember(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      character: json['character'] as String?,
      profilePath: json['profile_path'] as String?,
    );
  }
}

class CrewMember {
  final int id;
  final String name;
  final String? job;

  const CrewMember({required this.id, required this.name, this.job});

  factory CrewMember.fromJson(Map<String, dynamic> json) {
    return CrewMember(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      job: json['job'] as String?,
    );
  }
}

class MediaVideo {
  final String id;
  final String key;
  final String name;
  final String site;
  final String type;

  const MediaVideo({
    required this.id,
    required this.key,
    required this.name,
    required this.site,
    required this.type,
  });

  factory MediaVideo.fromJson(Map<String, dynamic> json) {
    return MediaVideo(
      id: (json['id'] as String?) ?? '',
      key: (json['key'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      site: (json['site'] as String?) ?? '',
      type: (json['type'] as String?) ?? '',
    );
  }
}

class MediaStill {
  final String filePath;

  const MediaStill({required this.filePath});

  factory MediaStill.fromJson(Map<String, dynamic> json) {
    return MediaStill(filePath: (json['file_path'] as String?) ?? '');
  }
}

class SeasonSummary {
  final int id;
  final String name;
  final int seasonNumber;
  final int? episodeCount;

  const SeasonSummary({
    required this.id,
    required this.name,
    required this.seasonNumber,
    this.episodeCount,
  });

  factory SeasonSummary.fromJson(Map<String, dynamic> json) {
    return SeasonSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? 'Temporada',
      seasonNumber: (json['season_number'] as num?)?.toInt() ?? 0,
      episodeCount: (json['episode_count'] as num?)?.toInt(),
    );
  }
}

class EpisodeItem {
  final int id;
  final String name;
  final int episodeNumber;
  final int seasonNumber;
  final String? overview;
  final String? stillPath;
  final int? runtime;
  final String? airDate;

  const EpisodeItem({
    required this.id,
    required this.name,
    required this.episodeNumber,
    required this.seasonNumber,
    this.overview,
    this.stillPath,
    this.runtime,
    this.airDate,
  });

  factory EpisodeItem.fromJson(Map<String, dynamic> json) {
    return EpisodeItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      episodeNumber: (json['episode_number'] as num?)?.toInt() ?? 1,
      seasonNumber: (json['season_number'] as num?)?.toInt() ?? 1,
      overview: json['overview'] as String?,
      stillPath: json['still_path'] as String?,
      runtime: (json['runtime'] as num?)?.toInt(),
      airDate: json['air_date'] as String?,
    );
  }
}

class SeasonDetails {
  final int id;
  final String name;
  final int seasonNumber;
  final List<EpisodeItem> episodes;

  const SeasonDetails({
    required this.id,
    required this.name,
    required this.seasonNumber,
    required this.episodes,
  });

  factory SeasonDetails.fromJson(Map<String, dynamic> json) {
    final rawEpisodes = json['episodes'] as List? ?? const [];
    return SeasonDetails(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      seasonNumber: (json['season_number'] as num?)?.toInt() ?? 0,
      episodes: rawEpisodes
          .whereType<Map>()
          .map((e) => EpisodeItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class MediaItem {
  final int id;
  final String? title;
  final String? name;
  final String? overview;
  final String? posterPath;
  final String? backdropPath;
  final String? releaseDate;
  final String? firstAirDate;
  final double? voteAverage;
  final String? originalLanguage;
  final int? runtime;
  final List<int> episodeRunTime;
  final int? numberOfSeasons;
  final String? tagline;
  final List<Genre> genres;
  final List<int> genreIds;
  final List<CastMember> cast;
  final List<CrewMember> crew;
  final List<CrewMember> createdBy;
  final List<MediaVideo> videos;
  final List<MediaStill> stills;
  final List<SeasonSummary> seasons;
  final String mediaType;

  const MediaItem({
    required this.id,
    this.title,
    this.name,
    this.overview,
    this.posterPath,
    this.backdropPath,
    this.releaseDate,
    this.firstAirDate,
    this.voteAverage,
    this.originalLanguage,
    this.runtime,
    this.episodeRunTime = const [],
    this.numberOfSeasons,
    this.tagline,
    this.genres = const [],
    this.genreIds = const [],
    this.cast = const [],
    this.crew = const [],
    this.createdBy = const [],
    this.videos = const [],
    this.stills = const [],
    this.seasons = const [],
    this.mediaType = 'movie',
  });

  bool get isTv => mediaType == 'tv';
  String get displayTitle => (title?.isNotEmpty == true ? title : name) ?? '';
  String? get displayDate => isTv ? (firstAirDate ?? releaseDate) : (releaseDate ?? firstAirDate);
  String get year {
    final date = displayDate;
    if (date != null && date.length >= 4) return date.substring(0, 4);
    return '—';
  }

  int? get displayDuration => isTv
      ? (episodeRunTime.isNotEmpty ? episodeRunTime.first : null)
      : runtime;

  CrewMember? get primaryDirector {
    if (isTv) return createdBy.isNotEmpty ? createdBy.first : null;
    for (final member in crew) {
      if (member.job == 'Director') return member;
    }
    return null;
  }

  MediaVideo? get youtubeTrailer {
    for (final v in videos) {
      if (v.site == 'YouTube' && v.type == 'Trailer') return v;
    }
    for (final v in videos) {
      if (v.site == 'YouTube' && v.type == 'Teaser') return v;
    }
    return null;
  }

  factory MediaItem.fromJson(
    Map<String, dynamic> json, {
    String mediaType = 'movie',
  }) {
    final credits = json['credits'] is Map
        ? Map<String, dynamic>.from(json['credits'] as Map)
        : const <String, dynamic>{};
    final videosMap = json['videos'] is Map
        ? Map<String, dynamic>.from(json['videos'] as Map)
        : const <String, dynamic>{};
    final imagesMap = json['images'] is Map
        ? Map<String, dynamic>.from(json['images'] as Map)
        : const <String, dynamic>{};

    return MediaItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String?,
      name: json['name'] as String?,
      overview: json['overview'] as String?,
      posterPath: json['poster_path'] as String?,
      backdropPath: json['backdrop_path'] as String?,
      releaseDate: json['release_date'] as String?,
      firstAirDate: json['first_air_date'] as String?,
      voteAverage: (json['vote_average'] as num?)?.toDouble(),
      originalLanguage: json['original_language'] as String?,
      runtime: (json['runtime'] as num?)?.toInt(),
      episodeRunTime: (json['episode_run_time'] as List? ?? const [])
          .whereType<num>()
          .map((e) => e.toInt())
          .toList(),
      numberOfSeasons: (json['number_of_seasons'] as num?)?.toInt(),
      tagline: json['tagline'] as String?,
      genres: (json['genres'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Genre.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      genreIds: (json['genre_ids'] as List? ?? const [])
          .whereType<num>()
          .map((e) => e.toInt())
          .toList(),
      cast: (credits['cast'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => CastMember.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      crew: (credits['crew'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => CrewMember.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      createdBy: (json['created_by'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => CrewMember.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      videos: (videosMap['results'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => MediaVideo.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      stills: (imagesMap['backdrops'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => MediaStill.fromJson(Map<String, dynamic>.from(e)))
          .where((s) => s.filePath.isNotEmpty)
          .toList(),
      seasons: (json['seasons'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => SeasonSummary.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      mediaType: mediaType,
    );
  }
}

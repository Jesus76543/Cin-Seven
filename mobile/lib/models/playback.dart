class PlaybackSession {
  final String manifestUrl;
  final int expiresInSeconds;

  const PlaybackSession({
    required this.manifestUrl,
    required this.expiresInSeconds,
  });

  factory PlaybackSession.fromJson(Map<String, dynamic> json) {
    return PlaybackSession(
      manifestUrl: (json['manifestUrl'] as String?) ?? '',
      expiresInSeconds: (json['expiresInSeconds'] as num?)?.toInt() ?? 3600,
    );
  }
}

class WatchProgress {
  final int movieId;
  final int positionSeconds;
  final int durationSeconds;

  const WatchProgress({
    required this.movieId,
    required this.positionSeconds,
    required this.durationSeconds,
  });

  factory WatchProgress.fromJson(Map<String, dynamic> json) {
    return WatchProgress(
      movieId: (json['movieId'] as num?)?.toInt() ?? 0,
      positionSeconds: (json['positionSeconds'] as num?)?.toInt() ?? 0,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
    );
  }
}

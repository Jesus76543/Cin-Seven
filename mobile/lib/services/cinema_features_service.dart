import '../core/network/api_client.dart';

class CinematicEventItem {
  final int id;
  final String title;
  final String category;
  final String description;
  final String eventDate;
  final String venueName;
  final int price;

  const CinematicEventItem({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.eventDate,
    required this.venueName,
    required this.price,
  });

  factory CinematicEventItem.fromJson(Map<String, dynamic> json) {
    return CinematicEventItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'Especial',
      description: (json['description'] as String?) ?? '',
      eventDate: (json['eventDate'] as String?) ??
          (json['event_date'] as String?) ??
          '',
      venueName: (json['venueName'] as String?) ??
          (json['venue_name'] as String?) ??
          '',
      price: (json['price'] as num?)?.toInt() ?? 0,
    );
  }
}

class MovieReviewItem {
  final int id;
  final int movieId;
  final String authorName;
  final int rating;
  final String comment;
  final String createdAt;

  const MovieReviewItem({
    required this.id,
    required this.movieId,
    required this.authorName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory MovieReviewItem.fromJson(Map<String, dynamic> json) {
    return MovieReviewItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      movieId: (json['movieId'] as num?)?.toInt() ??
          (json['movie_id'] as num?)?.toInt() ??
          0,
      authorName: (json['authorName'] as String?) ??
          (json['author_name'] as String?) ??
          'Cinéfilo',
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      comment: (json['comment'] as String?) ?? '',
      createdAt: (json['createdAt'] as String?) ??
          (json['created_at'] as String?) ??
          '',
    );
  }
}

class CinemaNotificationItem {
  final int id;
  final String title;
  final String message;
  final String kind;
  final bool isRead;

  const CinemaNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.kind,
    required this.isRead,
  });

  factory CinemaNotificationItem.fromJson(Map<String, dynamic> json) {
    return CinemaNotificationItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] as String?) ?? '',
      message: (json['message'] as String?) ?? '',
      kind: (json['kind'] as String?) ?? 'info',
      isRead: (json['isRead'] as bool?) ??
          (json['is_read'] as bool?) ??
          false,
    );
  }
}

class CinemaFeaturesService {
  final ApiClient _api;

  CinemaFeaturesService(this._api);

  Future<List<CinematicEventItem>> fetchEvents() async {
    final data = await _api.get('/events');
    if (data is Map && data['events'] is List) {
      return (data['events'] as List)
          .whereType<Map>()
          .map((e) => CinematicEventItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return const [];
  }

  Future<List<MovieReviewItem>> fetchReviews(int movieId) async {
    final data = await _api.get('/reviews/$movieId');
    if (data is Map && data['reviews'] is List) {
      return (data['reviews'] as List)
          .whereType<Map>()
          .map((e) => MovieReviewItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return const [];
  }

  Future<MovieReviewItem> createReview({
    required int movieId,
    required int rating,
    required String comment,
  }) async {
    final data = await _api.post(
      '/reviews',
      body: {'movieId': movieId, 'rating': rating, 'comment': comment},
    );
    return MovieReviewItem.fromJson(
      Map<String, dynamic>.from(data['review'] as Map),
    );
  }

  Future<List<CinemaNotificationItem>> fetchNotifications() async {
    final data = await _api.get('/notifications');
    if (data is Map && data['notifications'] is List) {
      return (data['notifications'] as List)
          .whereType<Map>()
          .map(
            (e) => CinemaNotificationItem.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();
    }
    return const [];
  }

  Future<void> markNotificationRead(int id) async {
    await _api.post('/notifications/$id/read');
  }

  Future<Map<String, int>> fetchAdminSummary() async {
    final data = await _api.get('/admin/summary');
    final stats = Map<String, dynamic>.from(data['stats'] as Map? ?? const {});
    return stats.map((k, v) => MapEntry(k, (v as num).toInt()));
  }

  Future<CinematicEventItem> createAdminEvent({
    required String title,
    required String category,
    required String description,
    required String eventDate,
    required String venueName,
    required int price,
  }) async {
    final data = await _api.post(
      '/admin/events',
      body: {
        'title': title,
        'category': category,
        'description': description,
        'eventDate': eventDate,
        'venueName': venueName,
        'price': price,
      },
    );
    return CinematicEventItem.fromJson(
      Map<String, dynamic>.from(data['event'] as Map),
    );
  }

  Future<void> deleteAdminEvent(int id) async {
    await _api.delete('/admin/events/$id');
  }
}

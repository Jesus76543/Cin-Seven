import 'cinema_catalog_data.dart';

class CinemaRoom {
  final String id;
  final int? databaseId;
  final String name;
  final String format;
  final int price;
  final int premiumSurcharge;
  final List<String> rows;
  final int seatsPerRow;
  final List<String> premiumRows;
  final List<String> times;
  final String theme;

  factory CinemaRoom.fromJson(Map<String, dynamic> json) {
    final slug = '${json['slug'] ?? json['id'] ?? 'sala'}';
    final rawTimes = json['times'];
    final times =
        rawTimes is List ? rawTimes.map((e) => '$e').toList() : const <String>[];
    final chars = 'ABCDEFGH'.split('');
    final rowCount = slug.toLowerCase().contains('luxe') ||
            slug.toLowerCase().contains('vip')
        ? 5
        : 7;
    final premiumRows = slug.toLowerCase().contains('luxe') ||
            slug.toLowerCase().contains('vip')
        ? const <String>[]
        : ['F', 'G'];
    return CinemaRoom(
      id: slug,
      databaseId: (json['id'] as num?)?.toInt(),
      name: '${json['name'] ?? 'Sala'}',
      format: '${json['format'] ?? '2D'}',
      price: (json['price'] as num?)?.toInt() ?? 100,
      premiumSurcharge: (json['premiumSurcharge'] as num?)?.toInt() ?? 25,
      rows: chars.take(rowCount).toList(),
      seatsPerRow: 10,
      premiumRows: premiumRows,
      times: times.isEmpty ? const ['13:00', '16:00', '19:00', '21:30'] : times,
      theme: slug.toLowerCase().contains('imax')
          ? 'imax'
          : slug.toLowerCase().contains('luxe') ||
                  slug.toLowerCase().contains('vip')
              ? 'luxe'
              : 'prime',
    );
  }

  const CinemaRoom({
    required this.id,
    this.databaseId,
    required this.name,
    required this.format,
    required this.price,
    required this.premiumSurcharge,
    required this.rows,
    required this.seatsPerRow,
    required this.premiumRows,
    required this.times,
    required this.theme,
  });

  int seatPrice(String seatId) {
    if (seatId.isEmpty) return price;
    return price + (premiumRows.contains(seatId[0]) ? premiumSurcharge : 0);
  }
}

class CinemaVenue {
  final String id;
  final int? databaseId;
  final String name;
  final String address;
  final List<CinemaRoom> rooms;

  const CinemaVenue({
    required this.id,
    this.databaseId,
    required this.name,
    required this.address,
    required this.rooms,
  });

  String get shortName => name.replaceFirst('CIN SEVEN · ', '');
  String get district =>
      address.contains(' · ') ? address.split(' · ').last : address;

  factory CinemaVenue.fromJson(Map<String, dynamic> json) {
    final halls = (json['halls'] as List? ?? const [])
        .whereType<Map>()
        .map((hall) => CinemaRoom.fromJson(Map<String, dynamic>.from(hall)))
        .toList();
    return CinemaVenue(
      id: '${json['slug'] ?? json['id'] ?? 'cinema'}',
      databaseId: (json['id'] as num?)?.toInt(),
      name: '${json['name'] ?? 'CIN SEVEN'}',
      address: '${json['address'] ?? json['district'] ?? ''}',
      rooms: halls.isEmpty ? cinemaVenues.first.rooms : halls,
    );
  }
}

class SeatZone {
  final String id;
  final String label;
  final List<String> rows;

  const SeatZone({required this.id, required this.label, required this.rows});

  String get rowRangeLabel =>
      rows.isEmpty ? '' : '${rows.first}–${rows.last}';
}

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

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
    final times = rawTimes is List ? rawTimes.map((e) => '$e').toList() : const <String>[];
    final chars = 'ABCDEFGH'.split('');
    final rowCount = slug.toLowerCase().contains('luxe') || slug.toLowerCase().contains('vip') ? 5 : 7;
    final premiumRows = slug.toLowerCase().contains('luxe') || slug.toLowerCase().contains('vip') ? const <String>[] : ['F', 'G'];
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
      theme: slug.toLowerCase().contains('imax') ? 'imax' : slug.toLowerCase().contains('luxe') || slug.toLowerCase().contains('vip') ? 'luxe' : 'prime',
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
  String get district => address.contains(' · ') ? address.split(' · ').last : address;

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

const List<CinemaVenue> cinemaVenues = [
  CinemaVenue(
    id: 'centro',
    name: 'CIN SEVEN · CENTRO',
    address: 'Av. Independencia 120 · Centro',
    rooms: [
      CinemaRoom(
        id: 'prime',
        name: 'CIN 7 PRIME',
        format: '4K LASER · DOLBY ATMOS',
        price: 125,
        premiumSurcharge: 25,
        rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G'],
        seatsPerRow: 10,
        premiumRows: ['F', 'G'],
        times: ['12:30', '15:20', '18:10', '21:00'],
        theme: 'prime',
      ),
      CinemaRoom(
        id: 'imax',
        name: 'CIN 7 IMAX',
        format: 'IMAX LASER · PANTALLA GIGANTE',
        price: 155,
        premiumSurcharge: 30,
        rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'],
        seatsPerRow: 12,
        premiumRows: ['G', 'H'],
        times: ['11:50', '14:50', '17:50', '20:50'],
        theme: 'imax',
      ),
      CinemaRoom(
        id: 'luxe',
        name: 'CIN 7 LUXE',
        format: 'BUTACA RECLINABLE · ATMOS',
        price: 185,
        premiumSurcharge: 0,
        rows: ['A', 'B', 'C', 'D', 'E'],
        seatsPerRow: 8,
        premiumRows: [],
        times: ['13:10', '16:10', '19:10', '22:10'],
        theme: 'luxe',
      ),
    ],
  ),
  CinemaVenue(
    id: 'norte',
    name: 'CIN SEVEN · NORTE',
    address: 'Paseo del Norte 880 · Zona Norte',
    rooms: [
      CinemaRoom(
        id: 'premiere',
        name: 'CIN 7 PREMIÈRE',
        format: '4K · SONIDO ENVOLVENTE',
        price: 115,
        premiumSurcharge: 20,
        rows: ['A', 'B', 'C', 'D', 'E', 'F'],
        seatsPerRow: 10,
        premiumRows: ['E', 'F'],
        times: ['12:15', '15:15', '18:15', '21:15'],
        theme: 'prime',
      ),
      CinemaRoom(
        id: 'ultra',
        name: 'CIN 7 ULTRA',
        format: 'PANTALLA XL · 4K LASER',
        price: 145,
        premiumSurcharge: 25,
        rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G'],
        seatsPerRow: 12,
        premiumRows: ['F', 'G'],
        times: ['12:45', '15:45', '18:45', '21:45'],
        theme: 'imax',
      ),
    ],
  ),
  CinemaVenue(
    id: 'sur',
    name: 'CIN SEVEN · SUR',
    address: 'Boulevard del Sur 540 · Distrito Sur',
    rooms: [
      CinemaRoom(
        id: 'studio',
        name: 'CIN 7 STUDIO',
        format: '4K · SONIDO CIN SEVEN',
        price: 99,
        premiumSurcharge: 15,
        rows: ['A', 'B', 'C', 'D', 'E', 'F'],
        seatsPerRow: 8,
        premiumRows: ['E', 'F'],
        times: ['13:00', '16:00', '19:00', '22:00'],
        theme: 'prime',
      ),
      CinemaRoom(
        id: 'black',
        name: 'CIN 7 BLACK',
        format: 'PANTALLA PANORÁMICA · ATMOS',
        price: 135,
        premiumSurcharge: 25,
        rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G'],
        seatsPerRow: 10,
        premiumRows: ['F', 'G'],
        times: ['12:00', '15:00', '18:00', '21:00'],
        theme: 'luxe',
      ),
    ],
  ),
];

class TicketPayment {
  final String method;
  final String status;
  final String reference;

  const TicketPayment({
    required this.method,
    required this.status,
    required this.reference,
  });

  factory TicketPayment.fromJson(Map<String, dynamic> json) {
    return TicketPayment(
      method: (json['method'] as String?) ?? 'Tarjeta de prueba',
      status: (json['status'] as String?) ?? 'APROBADO',
      reference: (json['reference'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'method': method,
        'status': status,
        'reference': reference,
      };
}

class DigitalTicket {
  final String code;
  final String eventKey;
  final int movieId;
  final String title;
  final String? poster;
  final String date;
  final String time;
  final String venue;
  final String venueShort;
  final String venueAddress;
  final String hall;
  final String format;
  final List<String> seats;
  final int price;
  final int total;
  final bool demo;
  final String customerEmail;
  final TicketPayment payment;
  final String createdAt;
  final String status; // 'active' | 'used'
  final String? checkedInAt;
  final String? checkedInByName;
  final String emailStatus; // 'idle' | 'sending' | 'sent' | 'failed'
  final String? emailError;

  bool get isUsed => status == 'used';

  const DigitalTicket({
    required this.code,
    required this.eventKey,
    required this.movieId,
    required this.title,
    this.poster,
    required this.date,
    required this.time,
    required this.venue,
    required this.venueShort,
    required this.venueAddress,
    required this.hall,
    required this.format,
    required this.seats,
    required this.price,
    required this.total,
    this.demo = true,
    required this.customerEmail,
    required this.payment,
    required this.createdAt,
    this.status = 'active',
    this.checkedInAt,
    this.checkedInByName,
    this.emailStatus = 'idle',
    this.emailError,
  });

  DigitalTicket copyWith({
    String? status,
    String? checkedInAt,
    String? checkedInByName,
    String? emailStatus,
    String? emailError,
  }) {
    return DigitalTicket(
      code: code,
      eventKey: eventKey,
      movieId: movieId,
      title: title,
      poster: poster,
      date: date,
      time: time,
      venue: venue,
      venueShort: venueShort,
      venueAddress: venueAddress,
      hall: hall,
      format: format,
      seats: seats,
      price: price,
      total: total,
      demo: demo,
      customerEmail: customerEmail,
      payment: payment,
      createdAt: createdAt,
      status: status ?? this.status,
      checkedInAt: checkedInAt ?? this.checkedInAt,
      checkedInByName: checkedInByName ?? this.checkedInByName,
      emailStatus: emailStatus ?? this.emailStatus,
      emailError: emailError,
    );
  }

  factory DigitalTicket.fromJson(Map<String, dynamic> json) {
    return DigitalTicket(
      code: (json['code'] as String?) ?? '',
      eventKey: (json['eventKey'] as String?) ?? '',
      movieId: (json['movieId'] as num?)?.toInt() ?? 0,
      title: (json['title'] as String?) ?? '',
      poster: json['poster'] as String?,
      date: (json['date'] as String?) ?? '',
      time: (json['time'] as String?) ?? '',
      venue: (json['venue'] as String?) ?? '',
      venueShort: (json['venueShort'] as String?) ?? 'CENTRO',
      venueAddress: (json['venueAddress'] as String?) ?? '',
      hall: (json['hall'] as String?) ?? 'Sala 1',
      format: (json['format'] as String?) ?? 'FUNCIÓN CIN SEVEN',
      seats: (json['seats'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      price: (json['price'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      demo: (json['demo'] as bool?) ?? true,
      customerEmail: (json['customerEmail'] as String?) ?? '',
      payment: TicketPayment.fromJson(
        Map<String, dynamic>.from(json['payment'] as Map? ?? const {}),
      ),
      createdAt: (json['createdAt'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'active',
      checkedInAt: json['checkedInAt'] as String?,
      checkedInByName: json['checkedInByName'] as String?,
      emailStatus: (json['emailStatus'] as String?) ?? 'idle',
      emailError: json['emailError'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'code': code,
        'eventKey': eventKey,
        'movieId': movieId,
        'title': title,
        'poster': poster,
        'date': date,
        'time': time,
        'venue': venue,
        'venueShort': venueShort,
        'venueAddress': venueAddress,
        'hall': hall,
        'format': format,
        'seats': seats,
        'price': price,
        'total': total,
        'demo': demo,
        'customerEmail': customerEmail,
        'payment': payment.toJson(),
        'createdAt': createdAt,
        'status': status,
        if (checkedInAt != null) 'checkedInAt': checkedInAt,
        if (checkedInByName != null) 'checkedInByName': checkedInByName,
        'emailStatus': emailStatus,
        if (emailError != null) 'emailError': emailError,
      };

  /// Cuerpo exacto validado por backend/src/routes/tickets.js.
  Map<String, dynamic> toEmailPayload() => {
        'title': title,
        'poster': poster,
        'date': date,
        'time': time,
        'venue': venue,
        'venueAddress': venueAddress,
        'hall': hall,
        'format': format,
        'seats': seats,
        'total': total,
        'code': code,
        'payment': {'reference': payment.reference},
      };
}

class ConcessionProduct {
  final String id;
  final String name;
  final String description;
  final int price;
  final String? imageAsset;
  final List<String> imageAssets;
  final String category;
  final bool combo;
  final String tag;
  final Color accent;

  const ConcessionProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.imageAsset,
    this.imageAssets = const [],
    required this.category,
    this.combo = false,
    required this.tag,
    required this.accent,
  });

  String? get primaryAsset =>
      imageAsset ?? (imageAssets.isNotEmpty ? imageAssets.first : null);
}

class ConcessionOrderItem {
  final ConcessionProduct product;
  final int quantity;

  const ConcessionOrderItem({required this.product, required this.quantity});
}

class ConcessionOrder {
  final String number;
  final List<ConcessionOrderItem> items;
  final int total;

  const ConcessionOrder({
    required this.number,
    required this.items,
    required this.total,
  });
}

const List<String> concessionCategories = [
  'Todo',
  'Combos',
  'Palomitas',
  'Bebidas',
  'Snacks',
  'Coleccionables',
];

const List<ConcessionProduct> concessionProducts = [
  ConcessionProduct(
    id: 'classic-popcorn',
    name: 'Palomitas clásicas',
    description: 'Recién hechas · tamaño grande',
    price: 89,
    imageAsset: 'assets/concessions/palomitas-clasicas.jpg',
    category: 'Palomitas',
    tag: 'FAVORITAS',
    accent: Color(0xFFC72E45),
  ),
  ConcessionProduct(
    id: 'caramel-popcorn',
    name: 'Palomitas caramelo',
    description: 'Crujientes con caramelo dulce',
    price: 109,
    imageAsset: 'assets/concessions/palomitas-caramelo.jpg',
    category: 'Palomitas',
    tag: 'DULCES',
    accent: Color(0xFFD68A36),
  ),
  ConcessionProduct(
    id: 'butter-popcorn',
    name: 'Palomitas mantequilla',
    description: 'Extra mantequilla · tamaño jumbo',
    price: 99,
    imageAsset: 'assets/concessions/popcorn.jpg',
    category: 'Palomitas',
    tag: 'JUMBO',
    accent: Color(0xFFBD7C29),
  ),
  ConcessionProduct(
    id: 'soda',
    name: 'Refresco',
    description: '600 ml · elige tu sabor favorito',
    price: 59,
    imageAsset: 'assets/concessions/refresco-helado.jpg',
    category: 'Bebidas',
    tag: 'BEBIDAS',
    accent: Color(0xFF6C50CF),
  ),
  ConcessionProduct(
    id: 'water',
    name: 'Agua natural',
    description: 'Agua embotellada · 600 ml',
    price: 39,
    imageAsset: 'assets/concessions/agua-purificada.jpg',
    category: 'Bebidas',
    tag: 'FRESCA',
    accent: Color(0xFF348AA8),
  ),
  ConcessionProduct(
    id: 'nachos',
    name: 'Nachos con queso',
    description: 'Totopos crujientes · queso caliente',
    price: 99,
    imageAsset: 'assets/concessions/nachos.jpg',
    category: 'Snacks',
    tag: 'ANTOJOS',
    accent: Color(0xFFD06D28),
  ),
  ConcessionProduct(
    id: 'hotdog',
    name: 'Hot dog clásico',
    description: 'Pan suave · salchicha · aderezos',
    price: 89,
    imageAsset: 'assets/concessions/hot-dog-clasico.jpg',
    category: 'Snacks',
    tag: 'RECIÉN HECHO',
    accent: Color(0xFFB84733),
  ),
  ConcessionProduct(
    id: 'chocolate',
    name: 'Chocolate de cine',
    description: 'Barra de chocolate con leche',
    price: 49,
    imageAsset: 'assets/concessions/chocolates.jpg',
    category: 'Snacks',
    tag: 'DULCE',
    accent: Color(0xFF80503C),
  ),
  ConcessionProduct(
    id: 'combo-pareja',
    name: 'Combo pareja',
    description: 'Palomitas grandes · 2 refrescos · chocolate',
    price: 199,
    imageAsset: 'assets/concessions/combo-pareja.jpg',
    category: 'Combos',
    combo: true,
    tag: 'FAVORITO',
    accent: Color(0xFFBB2D57),
  ),
  ConcessionProduct(
    id: 'combo-amigos',
    name: 'Combo entre amigos',
    description: 'Palomitas · nachos · 3 bebidas',
    price: 279,
    imageAsset: 'assets/concessions/combo-amigos.jpg',
    category: 'Combos',
    combo: true,
    tag: 'PARA COMPARTIR',
    accent: Color(0xFF5947BB),
  ),
  ConcessionProduct(
    id: 'combo-familiar',
    name: 'Combo familiar',
    description: 'Palomitas jumbo · nachos · 4 bebidas',
    price: 329,
    imageAsset: 'assets/concessions/combo-familiar.jpg',
    category: 'Combos',
    combo: true,
    tag: 'GRAN FORMATO',
    accent: Color(0xFF346F59),
  ),
  ConcessionProduct(
    id: 'combo-maraton',
    name: 'Combo maratón',
    description: '2 palomitas · 2 nachos · 4 bebidas',
    price: 359,
    imageAssets: [
      'assets/concessions/popcorn.jpg',
      'assets/concessions/soda-cup.jpg',
      'assets/concessions/nachos.jpg',
    ],
    category: 'Combos',
    combo: true,
    tag: 'PARA LA FUNCIÓN',
    accent: Color(0xFF324B91),
  ),
  ConcessionProduct(
    id: 'club-duo',
    name: 'Combo Dúo Club',
    description: 'Palomitas grandes · 2 refrescos · precio exclusivo de socio',
    price: 169,
    imageAssets: [
      'assets/concessions/palomitas-clasicas.jpg',
      'assets/concessions/refresco-helado.jpg',
    ],
    category: 'Combos',
    combo: true,
    tag: 'PRECIO CLUB',
    accent: Color(0xFFA72B50),
  ),
  ConcessionProduct(
    id: 'club-maraton',
    name: 'Combo Maratón Club',
    description: '2 palomitas · nachos · 4 bebidas · precio exclusivo de socio',
    price: 319,
    imageAssets: [
      'assets/concessions/popcorn.jpg',
      'assets/concessions/soda-cup.jpg',
      'assets/concessions/nachos.jpg',
    ],
    category: 'Combos',
    combo: true,
    tag: 'PRECIO CLUB',
    accent: Color(0xFF5A48A8),
  ),
  ConcessionProduct(
    id: 'collectible-bucket',
    name: 'Palomera colección Dune',
    description: 'Edición especial · dos modelos',
    price: 249,
    imageAsset: 'assets/concessions/palomera-dune.jpg',
    category: 'Coleccionables',
    tag: 'COLECCIONABLE',
    accent: Color(0xFF3D5968),
  ),
  ConcessionProduct(
    id: 'collectible-cup',
    name: 'Vaso CIN SEVEN',
    description: 'Vaso reutilizable · edición de colección',
    price: 169,
    imageAsset: 'assets/concessions/soda-cup.jpg',
    category: 'Coleccionables',
    tag: 'EDICIÓN CIN SEVEN',
    accent: Color(0xFFBB2841),
  ),
];

String dateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String addCalendarDays(String dateString, int days) {
  final parsed = DateTime.tryParse('${dateString}T12:00:00') ?? DateTime.now();
  return dateKey(parsed.add(Duration(days: days)));
}

String formatScreeningDate(String dateString) {
  final parsed = DateTime.tryParse('${dateString}T12:00:00');
  if (parsed == null) return dateString;
  try {
    return DateFormat('EEE d MMM', 'es_MX').format(parsed);
  } catch (_) {
    return DateFormat('EEE d MMM').format(parsed);
  }
}

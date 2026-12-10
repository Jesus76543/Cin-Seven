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

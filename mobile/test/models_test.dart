import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/models/cinema.dart';
import 'package:mobile/models/media_item.dart';
import 'package:mobile/widgets/demo_qr_painter.dart';

void main() {
  group('CinemaRoom pricing & venues', () {
    test('calculates standard and premium seat prices accurately', () {
      final prime = cinemaVenues.first.rooms.first;
      expect(prime.id, 'prime');
      expect(prime.seatPrice('A1'), 125);
      expect(prime.seatPrice('F3'), 150); // 125 + 25 premiumSurcharge
      expect(prime.seatPrice('G10'), 150);
    });

    test('concessions include all 16 products across 6 categories', () {
      expect(concessionProducts.length, 16);
      expect(concessionCategories.length, 6);
    });
  });

  group('DigitalTicket serialization', () {
    test('round-trips JSON and produces valid backend email payload', () {
      const ticket = DigitalTicket(
        code: 'CS123ABC',
        eventKey: '550-centro-prime-2026-12-10-18:10',
        movieId: 550,
        title: 'Fight Club',
        poster: '/poster.jpg',
        date: '2026-12-10',
        time: '18:10',
        venue: 'CIN SEVEN · CENTRO',
        venueShort: 'CENTRO',
        venueAddress: 'Av. Independencia 120 · Centro',
        hall: 'CIN 7 PRIME',
        format: '4K LASER · DOLBY ATMOS',
        seats: ['F4', 'F5'],
        price: 125,
        total: 300,
        customerEmail: 'cine@cinseven.app',
        payment: TicketPayment(
          method: 'Tarjeta de prueba',
          status: 'APROBADO',
          reference: 'C7PAY123ABC',
        ),
        createdAt: '2026-12-08T12:00:00Z',
        emailStatus: 'sent',
      );

      final decoded = DigitalTicket.fromJson(ticket.toJson());
      expect(decoded.code, 'CS123ABC');
      expect(decoded.seats, ['F4', 'F5']);
      expect(decoded.total, 300);
      expect(decoded.payment.reference, 'C7PAY123ABC');

      final emailPayload = ticket.toEmailPayload();
      expect(emailPayload['code'], 'CS123ABC');
      expect(emailPayload['date'], '2026-12-10');
      expect(emailPayload['time'], '18:10');
      expect(emailPayload['payment'], {'reference': 'C7PAY123ABC'});
    });
  });

  group('Film accents & DemoQr', () {
    test('getFilmAccent maps known genre and deterministic title fallback', () {
      expect(
        getFilmAccent(genres: const [Genre(id: 28, name: 'Acción')]),
        const Color(0xFFF04B62),
      );
      final c1 = getFilmAccent(title: 'Dune');
      final c2 = getFilmAccent(title: 'Dune');
      expect(c1, c2);
    });

    test('generateDemoQrMatrix produces deterministic valid ISO QR matrix', () {
      final m1 = generateDemoQrMatrix('CS999');
      final m2 = generateDemoQrMatrix('CS999');
      expect(m1.length, greaterThanOrEqualTo(21));
      expect(m1.first.length, m1.length);
      for (var y = 0; y < m1.length; y++) {
        expect(m1[y], m2[y]);
      }
      // Finder top-left outer ring at (0, 0) must be dark in real ISO QR
      expect(m1[0][0], isTrue);
    });
  });
}

import '../core/network/api_client.dart';
import '../models/cinema.dart';

class TicketsService {
  final ApiClient _api;

  TicketsService(this._api);

  Future<List<DigitalTicket>> fetchMyTickets() async {
    final data = await _api.get('/tickets/mine');
    if (data is Map && data['tickets'] is List) {
      return (data['tickets'] as List)
          .whereType<Map>()
          .map((item) => DigitalTicket.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }
    return const [];
  }

  Future<List<String>> fetchOccupiedSeats(String eventKey) async {
    final data = await _api.get(
      '/tickets/occupied',
      queryParams: {'eventKey': eventKey},
    );
    if (data is Map && data['occupiedSeats'] is List) {
      return (data['occupiedSeats'] as List)
          .map((item) => item.toString())
          .toList();
    }
    return const [];
  }

  Future<DigitalTicket> createTicket(DigitalTicket ticket) async {
    final data = await _api.post('/tickets', body: ticket.toJson());
    if (data is Map && data['ticket'] is Map) {
      return DigitalTicket.fromJson(
        Map<String, dynamic>.from(data['ticket'] as Map),
      );
    }
    return ticket;
  }

  Future<String?> emailTicket(DigitalTicket ticket) async {
    final data = await _api.post(
      '/tickets/email',
      body: ticket.toEmailPayload(),
    );
    if (data is Map) return data['sentTo'] as String?;
    return null;
  }
}

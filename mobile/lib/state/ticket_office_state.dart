import 'package:material_ui/material_ui.dart';
import '../core/network/api_client.dart';
import '../core/storage/local_storage.dart';
import '../models/cinema.dart';
import '../models/media_item.dart';
import '../services/home_widget_service.dart';
import '../services/movies_service.dart';
import '../services/tickets_service.dart';

class TicketOfficeState extends ChangeNotifier {
  final LocalStorage storage;
  final MoviesService moviesService;
  final TicketsService ticketsService;

  TicketOfficeState({
    required this.storage,
    required this.moviesService,
    required this.ticketsService,
  });

  List<MediaItem> _nowPlaying = [];
  List<MediaItem> _upcoming = [];
  bool _loading = false;
  bool _loadedOnce = false;
  String _error = '';

  List<DigitalTicket> _tickets = [];
  bool _syncingTickets = false;
  String? _activeAccountEmail;
  final Map<String, List<String>> _occupiedByEvent = {};

  final Map<String, int> _concessionCart = {};
  String _activeConcessionCategory = 'Todo';
  String _featuredConcessionId = concessionProducts.first.id;
  ConcessionOrder? _lastConcessionOrder;

  List<MediaItem> get nowPlaying => _nowPlaying;
  List<MediaItem> get presaleMovies {
    final playingIds = _nowPlaying.map((m) => m.id).toSet();
    final today = dateKey(DateTime.now());
    return _upcoming
        .where(
          (movie) =>
              !playingIds.contains(movie.id) &&
              (movie.releaseDate == null ||
                  movie.releaseDate!.isEmpty ||
                  movie.releaseDate!.compareTo(today) >= 0),
        )
        .toList();
  }

  bool get loading => _loading;
  String get error => _error;
  bool get loadedOnce => _loadedOnce;
  bool get syncingTickets => _syncingTickets;

  List<String> occupiedSeatsForEvent(String eventKey) {
    final merged = <String>{
      ...?_occupiedByEvent[eventKey],
      for (final t in _tickets)
        if (t.eventKey == eventKey) ...t.seats,
    };
    final list = merged.toList()..sort();
    return list;
  }

  List<DigitalTicket> ticketsForUser(String? email) {
    if (email == null || email.trim().isEmpty) return const [];
    final normalized = email.trim().toLowerCase();
    return _tickets
        .where(
          (t) =>
              !t.isUsed &&
              t.customerEmail.trim().toLowerCase() == normalized,
        )
        .toList();
  }

  Map<String, int> get concessionCart => Map.unmodifiable(_concessionCart);
  int get concessionCount =>
      _concessionCart.values.fold(0, (sum, qty) => sum + qty);

  int get concessionTotal => concessionProducts.fold(
        0,
        (sum, product) =>
            sum + product.price * (_concessionCart[product.id] ?? 0),
      );

  String get activeConcessionCategory => _activeConcessionCategory;
  String get featuredConcessionId => _featuredConcessionId;

  List<ConcessionProduct> get visibleConcessions =>
      _activeConcessionCategory == 'Todo'
          ? concessionProducts
          : concessionProducts
              .where((p) => p.category == _activeConcessionCategory)
              .toList();

  ConcessionProduct get featuredConcession =>
      concessionProducts.firstWhere(
        (p) => p.id == _featuredConcessionId,
        orElse: () => concessionProducts.first,
      );

  ConcessionOrder? get lastConcessionOrder => _lastConcessionOrder;

  Future<void> _syncHomeWidget() async {
    final presales = presaleMovies;
    final featured = presales.isNotEmpty
        ? presales.first
        : (_nowPlaying.isNotEmpty ? _nowPlaying.first : null);
    await HomeWidgetService.syncWidget(
      tickets: _tickets,
      featuredMovie: featured,
      isPresale: presales.isNotEmpty,
    );
  }

  Future<void> setActiveAccount(String? email) async {
    final normalized = email?.trim().toLowerCase();
    final nextAccount = normalized == null || normalized.isEmpty ? null : normalized;
    if (_activeAccountEmail == nextAccount) return;
    _activeAccountEmail = nextAccount;
    if (nextAccount == null) {
      _tickets = [];
      notifyListeners();
      await _syncHomeWidget();
      return;
    }
    final rawList = await storage.getDemoTickets(nextAccount);
    if (_activeAccountEmail != nextAccount) return;
    _tickets = rawList.map(DigitalTicket.fromJson).toList();
    notifyListeners();
    await _syncHomeWidget();
    await syncMyTickets(silent: true);
  }

  Future<void> syncMyTickets({bool silent = false}) async {
    final token = await storage.getSessionToken();
    final accountEmail = _activeAccountEmail;
    if (token == null || token.isEmpty || accountEmail == null) return;
    _syncingTickets = true;
    if (!silent) notifyListeners();
    try {
      final serverTickets = await ticketsService.fetchMyTickets();
      if (_activeAccountEmail != accountEmail) return;
      final localStatusByCode = {
        for (final t in _tickets) t.code: (t.emailStatus, t.emailError),
      };
      _tickets = serverTickets.map((t) {
        final local = localStatusByCode[t.code];
        if (local != null && local.$1 != 'idle') {
          return t.copyWith(emailStatus: local.$1, emailError: local.$2);
        }
        return t;
      }).toList();
      await storage.saveDemoTickets(accountEmail, _tickets.map((t) => t.toJson()).toList());
      _syncHomeWidget();
    } catch (_) {
      // Mantiene los boletos cacheados localmente si no hay conexión.
    } finally {
      _syncingTickets = false;
      notifyListeners();
    }
  }

  Future<List<String>> refreshOccupiedSeats(String eventKey) async {
    try {
      final seats = await ticketsService.fetchOccupiedSeats(eventKey);
      _occupiedByEvent[eventKey] = seats;
      notifyListeners();
      return seats;
    } catch (_) {
      return occupiedSeatsForEvent(eventKey);
    }
  }

  Future<DigitalTicket> purchaseTicket(DigitalTicket draft) async {
    try {
      final created = await ticketsService.createTicket(draft);
      await saveTicket(created);
      final updated = <String>{
        ...?_occupiedByEvent[draft.eventKey],
        ...created.seats,
      }.toList()
        ..sort();
      _occupiedByEvent[draft.eventKey] = updated;
      notifyListeners();
      return created;
    } on ApiException catch (err) {
      if (err.statusCode == 409) {
        final data = err.data;
        if (data is Map && data['occupiedSeats'] is List) {
          _occupiedByEvent[draft.eventKey] = (data['occupiedSeats'] as List)
              .map((s) => s.toString())
              .toList();
          notifyListeners();
        } else {
          await refreshOccupiedSeats(draft.eventKey);
        }
      }
      rethrow;
    }
  }

  Future<void> loadBillboard({bool force = false}) async {
    if (_loading || (_loadedOnce && !force)) return;
    _loading = true;
    _error = '';
    notifyListeners();

    try {
      final results = await Future.wait([
        moviesService.getList('/movie/now_playing'),
        moviesService.getList('/movie/upcoming'),
      ]);
      _nowPlaying = results[0];
      _upcoming = results[1];
      _loadedOnce = true;
      _syncHomeWidget();
    } catch (err) {
      _error = err.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> saveTicket(DigitalTicket ticket) async {
    final accountEmail = _activeAccountEmail;
    if (accountEmail == null) return;
    _tickets = [
      ticket,
      ..._tickets.where((existing) => existing.code != ticket.code),
    ];
    notifyListeners();
    await storage.saveDemoTickets(accountEmail, _tickets.map((t) => t.toJson()).toList());
    _syncHomeWidget();
  }

  Future<DigitalTicket> sendTicketEmail(DigitalTicket ticket) async {
    final sending = ticket.copyWith(emailStatus: 'sending');
    await saveTicket(sending);
    try {
      await ticketsService.emailTicket(ticket);
      final sent = ticket.copyWith(emailStatus: 'sent');
      await saveTicket(sent);
      return sent;
    } catch (err) {
      final failed = ticket.copyWith(
        emailStatus: 'failed',
        emailError: err.toString(),
      );
      await saveTicket(failed);
      return failed;
    }
  }

  void selectConcessionCategory(String category) {
    _activeConcessionCategory = category;
    final list = visibleConcessions;
    if (list.isNotEmpty && !list.any((p) => p.id == _featuredConcessionId)) {
      _featuredConcessionId = list.first.id;
    }
    notifyListeners();
  }

  void setFeaturedConcession(String productId) {
    _featuredConcessionId = productId;
    notifyListeners();
  }

  void stepFeaturedConcession(int direction) {
    final list = visibleConcessions;
    if (list.isEmpty) return;
    final currentIndex = list
        .indexWhere((p) => p.id == _featuredConcessionId)
        .clamp(0, list.length - 1);
    final nextIndex = (currentIndex + direction + list.length) % list.length;
    _featuredConcessionId = list[nextIndex].id;
    notifyListeners();
  }

  void changeConcessionQuantity(String productId, int delta) {
    final current = _concessionCart[productId] ?? 0;
    final next = current + delta;
    if (next <= 0) {
      _concessionCart.remove(productId);
    } else {
      _concessionCart[productId] = next;
    }
    notifyListeners();
  }

  ConcessionOrder? placeConcessionOrder() {
    if (concessionCount == 0) return null;
    final items = concessionProducts
        .where((p) => (_concessionCart[p.id] ?? 0) > 0)
        .map((p) => ConcessionOrderItem(product: p, quantity: _concessionCart[p.id]!))
        .toList();
    final total = concessionTotal;
    final suffix = DateTime.now().millisecondsSinceEpoch.toString();
    final order = ConcessionOrder(
      number: 'C7-${suffix.substring(suffix.length - 6)}',
      items: items,
      total: total,
    );
    _concessionCart.clear();
    _lastConcessionOrder = order;
    notifyListeners();
    return order;
  }

  void dismissConcessionOrder() {
    _lastConcessionOrder = null;
    notifyListeners();
  }
}

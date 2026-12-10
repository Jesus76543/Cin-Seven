import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../models/cinema.dart';
import '../../models/media_item.dart';
import '../../state/app_state.dart';
import '../../state/ticket_office_state.dart';
import 'booking/booking_confirmation_step.dart';
import 'booking/booking_seat_step.dart';
import 'booking/booking_summary_step.dart';
import 'demo_payment_dialog.dart';

class TicketBookingScreen extends StatefulWidget {
  final MediaItem movie;
  final bool presale;
  final String? initialVenueId;
  final String? initialRoomId;
  final String? initialTime;
  final String? initialDate;
  final CinemaVenue? initialVenue;
  final CinemaRoom? initialRoom;
  final String customerEmail;
  final String customerName;

  const TicketBookingScreen({
    super.key,
    required this.movie,
    required this.presale,
    this.initialVenueId,
    this.initialRoomId,
    this.initialTime,
    this.initialDate,
    this.initialVenue,
    this.initialRoom,
    required this.customerEmail,
    required this.customerName,
  });

  @override
  State<TicketBookingScreen> createState() => _TicketBookingScreenState();
}

class _TicketBookingScreenState extends State<TicketBookingScreen> {
  late String _date;
  late String _venueId;
  late String _roomId;
  late String _time;
  String _seatZoneId = 'all';
  final List<String> _selectedSeats = [];
  DigitalTicket? _bookedTicket;
  int _phase = 0; // 0: Asientos 3D · 1: Confirmar y pagar
  bool _loadingSeats = false;
  bool _purchasing = false;

  CinemaVenue get _venue =>
      widget.initialVenue ??
      cinemaVenues.firstWhere(
        (v) => v.id == _venueId,
        orElse: () => cinemaVenues.first,
      );

  CinemaRoom get _room =>
      widget.initialRoom ??
      _venue.rooms.firstWhere(
        (r) => r.id == _roomId,
        orElse: () => _venue.rooms.first,
      );

  String get _eventKey =>
      '${widget.movie.id}-$_venueId-${_room.id}-$_date-$_time';

  List<SeatZone> get _seatZones {
    final rows = _room.rows;
    final firstEnd = (rows.length / 3).ceil();
    final secondEnd = (rows.length * 2 / 3).ceil();
    return [
      SeatZone(id: 'front', label: 'Frontal', rows: rows.sublist(0, firstEnd)),
      SeatZone(
        id: 'center',
        label: 'Centro',
        rows: rows.sublist(firstEnd, secondEnd),
      ),
      SeatZone(
        id: 'back',
        label: _room.premiumRows.isNotEmpty ? 'Preferente' : 'Posterior',
        rows: rows.sublist(secondEnd),
      ),
    ].where((z) => z.rows.isNotEmpty).toList();
  }

  SeatZone get _activeZone {
    if (_seatZoneId == 'all') {
      return SeatZone(id: 'all', label: 'Sala completa', rows: _room.rows);
    }
    return _seatZones.firstWhere(
      (z) => z.id == _seatZoneId,
      orElse: () =>
          SeatZone(id: 'all', label: 'Sala completa', rows: _room.rows),
    );
  }

  int get _totalPrice =>
      _selectedSeats.fold(0, (sum, seat) => sum + _room.seatPrice(seat));

  @override
  void initState() {
    super.initState();
    final today = dateKey(DateTime.now());
    final release = widget.movie.releaseDate;
    final defaultDate = widget.presale &&
            release != null &&
            release.isNotEmpty &&
            release.compareTo(today) >= 0
        ? release
        : today;
    _date = (widget.initialDate != null && widget.initialDate!.isNotEmpty)
        ? widget.initialDate!
        : defaultDate;
    _venueId = widget.initialVenueId ??
        widget.initialVenue?.id ??
        cinemaVenues.first.id;
    _roomId = widget.initialRoomId ??
        widget.initialRoom?.id ??
        _venue.rooms.first.id;
    _time = widget.initialTime ??
        (_room.times.length > 1 ? _room.times[1] : _room.times.first);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refreshOccupiedSeats();
    });
  }

  Future<void> _refreshOccupiedSeats() async {
    setState(() => _loadingSeats = true);
    final officeState = context.read<TicketOfficeState>();
    final occupied = await officeState.refreshOccupiedSeats(_eventKey);
    if (!mounted) return;
    setState(() {
      _loadingSeats = false;
      _selectedSeats.removeWhere(occupied.contains);
    });
  }

  void _toggleSeat(String seatId, List<String> taken) {
    if (taken.contains(seatId)) return;
    setState(() {
      if (_selectedSeats.contains(seatId)) {
        _selectedSeats.remove(seatId);
      } else if (_selectedSeats.length < 6) {
        _selectedSeats.add(seatId);
      }
    });
  }

  Future<void> _proceedToPayment() async {
    if (_selectedSeats.isEmpty || _purchasing) return;
    final paid = await showDialog<bool>(
      context: context,
      builder: (_) => DemoPaymentDialog(
        movieTitle: widget.movie.displayTitle,
        total: _totalPrice,
        customerEmail: widget.customerEmail,
        customerName: widget.customerName,
      ),
    );
    if (paid != true || !mounted) return;

    setState(() => _purchasing = true);

    final stamp =
        DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase();
    final draft = DigitalTicket(
      code: 'CS$stamp',
      eventKey: _eventKey,
      movieId: widget.movie.id,
      title: widget.movie.displayTitle,
      poster: widget.movie.posterPath,
      date: _date,
      time: _time,
      venue: _venue.name,
      venueShort: _venue.shortName,
      venueAddress: _venue.address,
      hall: _room.name,
      format: _room.format,
      seats: List<String>.from(_selectedSeats),
      price: _room.price,
      total: _totalPrice,
      customerEmail: widget.customerEmail,
      payment: TicketPayment(
        method: 'Tarjeta de prueba',
        status: 'APROBADO',
        reference: 'C7PAY$stamp',
      ),
      createdAt: DateTime.now().toIso8601String(),
      emailStatus: 'sending',
    );

    final officeState = context.read<TicketOfficeState>();
    try {
      final created = await officeState.purchaseTicket(draft);
      if (!mounted) return;
      setState(() {
        _purchasing = false;
        _bookedTicket = created;
      });
      final updated = await officeState.sendTicketEmail(created);
      if (mounted) setState(() => _bookedTicket = updated);
    } on ApiException catch (err) {
      if (!mounted) return;
      if (err.statusCode == 409) {
        final takenNow = officeState.occupiedSeatsForEvent(_eventKey);
        setState(() {
          _purchasing = false;
          _selectedSeats.removeWhere(takenNow.contains);
          _phase = 0;
        });
      } else {
        setState(() => _purchasing = false);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message)),
      );
    } catch (err) {
      if (!mounted) return;
      setState(() => _purchasing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString())),
      );
    }
  }

  Future<void> _resendEmail() async {
    final current = _bookedTicket;
    if (current == null) return;
    setState(() => _bookedTicket = current.copyWith(emailStatus: 'sending'));
    final updated =
        await context.read<TicketOfficeState>().sendTicketEmail(current);
    if (mounted) setState(() => _bookedTicket = updated);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppState>().isDark;
    final officeState = context.watch<TicketOfficeState>();
    final takenSeats = officeState.occupiedSeatsForEvent(_eventKey);

    final scaffoldBg = isDark ? const Color(0xFF111014) : AppColors.lightBg;
    final barBg = isDark ? const Color(0xF5111014) : AppColors.lightSurface;
    final ink = isDark ? Colors.white : AppColors.lightText;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: barBg,
        foregroundColor: ink,
        automaticallyImplyLeading: false,
        leading: IconButton(
          onPressed: () {
            if (_bookedTicket == null && _phase > 0) {
              setState(() => _phase -= 1);
            } else {
              Navigator.of(context).pop();
            }
          },
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          tooltip: 'Regresar',
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.movie.displayTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: ink,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '${_venue.shortName} · ${_room.name} · ${formatScreeningDate(_date)} $_time',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isDark ? const Color(0xFFFF8893) : AppColors.accent,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
            tooltip: 'Cerrar taquilla',
          ),
        ],
      ),
      body: _bookedTicket != null
          ? BookingConfirmationStep(
              ticket: _bookedTicket!,
              customerEmail: widget.customerEmail,
              isDark: isDark,
              onResendEmail: _resendEmail,
              onDone: () => Navigator.of(context).pop(),
            )
          : Column(
              children: [
                _buildPhaseStepper(isDark),
                if (_loadingSeats || _purchasing)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: AppColors.accent,
                    backgroundColor: Colors.transparent,
                  ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: CinemaMotion.fast,
                    switchInCurve: CinemaMotion.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: KeyedSubtree(
                      key: ValueKey(_phase),
                      child: _phase == 0
                          ? BookingSeatStep(
                              room: _room,
                              movie: widget.movie,
                              seatZones: _seatZones,
                              seatZoneId: _seatZoneId,
                              activeZone: _activeZone,
                              selectedSeats: _selectedSeats,
                              takenSeats: takenSeats,
                              isDark: isDark,
                              onSelectZone: (id) =>
                                  setState(() => _seatZoneId = id),
                              onToggleSeat: (seatId) =>
                                  _toggleSeat(seatId, takenSeats),
                            )
                          : BookingSummaryStep(
                              movie: widget.movie,
                              presale: widget.presale,
                              venue: _venue,
                              room: _room,
                              date: _date,
                              time: _time,
                              selectedSeats: _selectedSeats,
                              customerEmail: widget.customerEmail,
                              totalPrice: _totalPrice,
                              isDark: isDark,
                            ),
                    ),
                  ),
                ),
                _buildPhaseDock(isDark),
              ],
            ),
    );
  }

  Widget _buildPhaseStepper(bool isDark) {
    const steps = [
      (0, '1. Asientos 3D', Icons.threed_rotation_rounded),
      (1, '2. Confirmar y pagar', Icons.confirmation_number_outlined),
    ];

    final bg = isDark ? const Color(0xFF151319) : AppColors.lightSurface;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.lightBorder;
    final doneBg = isDark ? const Color(0xFF1E1A24) : const Color(0xFFF3EFF6);
    final ink = isDark ? Colors.white : AppColors.lightText;
    final muted = isDark ? const Color(0xFF8B8493) : AppColors.lightMuted;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      decoration: BoxDecoration(
        color: bg,
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Row(
        children: [
          for (int i = 0; i < steps.length; i++) ...[
            Expanded(
              child: GestureDetector(
                onTap: () {
                  final target = steps[i].$1;
                  if (target == 1 && _selectedSeats.isEmpty) return;
                  setState(() => _phase = target);
                },
                child: AnimatedContainer(
                  duration: CinemaMotion.fast,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: _phase == steps[i].$1
                        ? AppColors.accent.withValues(alpha: isDark ? 0.22 : 0.14)
                        : (_phase > steps[i].$1 ? doneBg : Colors.transparent),
                    border: Border.all(
                      color: _phase == steps[i].$1
                          ? AppColors.accent
                          : (_phase > steps[i].$1
                              ? border
                              : border.withValues(alpha: 0.7)),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _phase > steps[i].$1
                            ? Icons.check_circle_rounded
                            : steps[i].$3,
                        size: 13,
                        color: _phase == steps[i].$1
                            ? AppColors.accent
                            : (_phase > steps[i].$1
                                ? const Color(0xFF2FA875)
                                : muted),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          steps[i].$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _phase >= steps[i].$1 ? ink : muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (i < steps.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildPhaseDock(bool isDark) {
    final bool canAdvance = _selectedSeats.isNotEmpty && !_purchasing;
    final String primaryLabel = _phase == 0
        ? 'Continuar · \$$_totalPrice MXN'
        : (_purchasing
            ? 'Registrando boletos…'
            : 'Pagar y generar boleto · \$$_totalPrice MXN');

    final dockBg = isDark ? const Color(0xFF111014) : AppColors.lightSurface;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.13)
        : AppColors.lightBorder;
    final ink = isDark ? Colors.white : AppColors.lightText;
    final muted = isDark ? const Color(0xFFB5AEBA) : AppColors.lightMuted;

    void onPrimaryTap() {
      if (!canAdvance) return;
      if (_phase == 0) {
        setState(() => _phase = 1);
      } else {
        _proceedToPayment();
      }
    }

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: BoxDecoration(
        color: dockBg,
        border: Border(top: BorderSide(color: border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _selectedSeats.isEmpty
                      ? 'Toca una o más butacas en la sala 3D (máx. 6)'
                      : '${_selectedSeats.length} ${_selectedSeats.length == 1 ? 'butaca' : 'butacas'}: ${_selectedSeats.join(', ')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '\$$_totalPrice MXN',
                style: TextStyle(
                  color: ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              if (_phase == 1) ...[
                OutlinedButton(
                  onPressed: () => setState(() => _phase = 0),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ink,
                    side: BorderSide(color: border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  child: const Text('Asientos'),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: CinemaPressable(
                  onTap: canAdvance ? onPrimaryTap : null,
                  child: AnimatedContainer(
                    duration: CinemaMotion.fast,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(7),
                      gradient: !canAdvance
                          ? null
                          : const LinearGradient(
                              colors: [Color(0xFFEF3449), Color(0xFFA3162D)],
                            ),
                      color: !canAdvance
                          ? AppColors.accent.withValues(alpha: 0.25)
                          : null,
                      boxShadow: !canAdvance
                          ? null
                          : [
                              BoxShadow(
                                color: AppColors.accent.withValues(alpha: 0.35),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Text(
                      primaryLabel,
                      style: TextStyle(
                        color: !canAdvance
                            ? (isDark ? Colors.white54 : Colors.black38)
                            : Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_phase == 1) ...[
            const SizedBox(height: 6),
            Text(
              'Pago de prueba: no se procesa ningún cargo real.',
              style: TextStyle(color: muted, fontSize: 10),
            ),
          ],
        ],
      ),
    );
  }
}

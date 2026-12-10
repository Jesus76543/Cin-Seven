import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/config/app_config.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../models/cinema.dart';
import '../../models/media_item.dart';
import '../../state/app_state.dart';
import '../../state/ticket_office_state.dart';
import '../../widgets/cinema_room_perspective.dart';
import '../../widgets/ticket_carousel.dart';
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

  CinemaVenue get _venue => widget.initialVenue ?? cinemaVenues.firstWhere(
        (v) => v.id == _venueId,
        orElse: () => cinemaVenues.first,
      );

  CinemaRoom get _room => widget.initialRoom ?? _venue.rooms.firstWhere(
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
    _venueId = widget.initialVenueId ?? widget.initialVenue?.id ?? cinemaVenues.first.id;
    _roomId = widget.initialRoomId ?? widget.initialRoom?.id ?? _venue.rooms.first.id;
    _time = widget.initialTime ?? (_room.times.length > 1 ? _room.times[1] : _room.times.first);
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
    final code = 'CS$stamp';
    final reference = 'C7PAY$stamp';
    final draft = DigitalTicket(
      code: code,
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
        reference: reference,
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
          ? _buildBookedState(_bookedTicket!, isDark)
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
                          ? _buildSeatsPhase(context, takenSeats, isDark)
                          : _buildSummaryPhase(context, isDark),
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

  void _openSeatListSheet(List<String> takenSeats, bool isDark) {
    final sheetBg = isDark ? const Color(0xFF151319) : const Color(0xFFFBFAFF);
    final chipBg = isDark ? const Color(0xFF231C24) : const Color(0xFFF3EFF6);
    final disabledBg = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : Colors.black.withValues(alpha: 0.04);
    final ink = isDark ? Colors.white : AppColors.lightText;
    final disabledInk = isDark ? Colors.white24 : Colors.black26;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : AppColors.lightBorder;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'SELECCIÓN RÁPIDA POR LISTA',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_selectedSeats.length}/6',
                    style: TextStyle(
                      color: ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final row in _room.rows)
                        for (var num = 1; num <= _room.seatsPerRow; num++)
                          Builder(
                            builder: (_) {
                              final id = '$row$num';
                              final selected = _selectedSeats.contains(id);
                              final disabled = takenSeats.contains(id) ||
                                  (_activeZone.id != 'all' &&
                                      !_activeZone.rows.contains(row));
                              return InkWell(
                                onTap: disabled
                                    ? null
                                    : () {
                                        _toggleSeat(id, takenSeats);
                                        setSheetState(() {});
                                      },
                                borderRadius: BorderRadius.circular(5),
                                child: Container(
                                  width: 40,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 7),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(5),
                                    color: selected
                                        ? const Color(0xFFBD2335)
                                        : (disabled ? disabledBg : chipBg),
                                    border: Border.all(
                                      color: selected
                                          ? const Color(0xFFFF6E7B)
                                          : border,
                                    ),
                                  ),
                                  child: Text(
                                    id,
                                    style: TextStyle(
                                      color: disabled
                                          ? disabledInk
                                          : (selected ? Colors.white : ink),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSeatsPhase(
    BuildContext context,
    List<String> takenSeats,
    bool isDark,
  ) {
    final btnBg = isDark ? const Color(0xFF1D1A22) : Colors.white;
    final btnBorder = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : AppColors.lightBorder;
    final ink = isDark ? Colors.white : AppColors.lightText;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _ZoneChip(
                        label: 'Sala completa',
                        selected: _seatZoneId == 'all',
                        isDark: isDark,
                        onTap: () => setState(() => _seatZoneId = 'all'),
                      ),
                      ..._seatZones.map(
                        (z) => Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: _ZoneChip(
                            label: z.label,
                            range: z.rowRangeLabel,
                            selected: _seatZoneId == z.id,
                            isDark: isDark,
                            onTap: () => setState(() => _seatZoneId = z.id),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _openSeatListSheet(takenSeats, isDark),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                  decoration: BoxDecoration(
                    color: btnBg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: btnBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.grid_view_rounded, size: 13, color: ink),
                      const SizedBox(width: 4),
                      Text(
                        'Lista',
                        style: TextStyle(
                          color: ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Vista 3D expandida sin scroll con zoom amplio y botones +/-/Ver todos
          Expanded(
            child: CinemaRoomPerspective(
              room: _room,
              backdropPath: widget.movie.backdropPath,
              posterPath: widget.movie.posterPath,
              activeZone: _activeZone,
              selectedSeats: _selectedSeats,
              takenSeats: takenSeats,
              onToggleSeat: (seatId) => _toggleSeat(seatId, takenSeats),
              expandStage: true,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: [
              _LegendItem(
                color: const Color(0xFF842832),
                label: 'Disponible',
                isDark: isDark,
              ),
              _LegendItem(
                color: AppColors.accent,
                label: 'Tu selección',
                isDark: isDark,
              ),
              _LegendItem(
                color: const Color(0xFF242124),
                label: 'Ocupado',
                isDark: isDark,
              ),
              if (_room.premiumSurcharge > 0)
                _LegendItem(
                  color: const Color(0xFF6B1E29),
                  borderColor: const Color(0xFFEB4B57),
                  label: 'Preferente +\$${_room.premiumSurcharge}',
                  isDark: isDark,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryPhase(BuildContext context, bool isDark) {
    final posterUrl =
        AppConfig.tmdbImageUrl(widget.movie.posterPath, size: 'w342');
    final standardSeats = _selectedSeats
        .where((s) => !_room.premiumRows.contains(s[0]))
        .toList();
    final premiumSeats =
        _selectedSeats.where((s) => _room.premiumRows.contains(s[0])).toList();

    final cardBg = isDark ? const Color(0xFF18151D) : Colors.white;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.1)
        : AppColors.lightBorder;
    final ink = isDark ? Colors.white : AppColors.lightText;
    final muted = isDark ? const Color(0xFFB4ACB9) : AppColors.lightMuted;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: posterUrl.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: posterUrl,
                              width: 58,
                              height: 84,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              width: 58,
                              height: 84,
                              color: isDark
                                  ? const Color(0xFF28171D)
                                  : const Color(0xFFEDE8F2),
                            ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.presale
                                ? 'RESUMEN DE PREVENTA'
                                : 'RESUMEN DE RESERVA',
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.movie.displayTitle,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: ink,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_room.name} · ${_room.format}',
                            style: TextStyle(
                              color: muted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(color: border),
                const SizedBox(height: 10),
                _SummaryRow(
                  label: 'Complejo',
                  value: _venue.name,
                  isDark: isDark,
                ),
                _SummaryRow(
                  label: 'Función',
                  value: '${formatScreeningDate(_date)} · $_time',
                  isDark: isDark,
                ),
                _SummaryRow(
                  label: 'Asientos (${_selectedSeats.length})',
                  value: _selectedSeats.join(', '),
                  highlight: true,
                  isDark: isDark,
                ),
                _SummaryRow(
                  label: 'Correo',
                  value: widget.customerEmail,
                  isDark: isDark,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DESGLOSE',
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                if (standardSeats.isNotEmpty)
                  _SummaryRow(
                    label:
                        '${standardSeats.length}× Estándar (${standardSeats.join(', ')})',
                    value: '\$${standardSeats.length * _room.price} MXN',
                    isDark: isDark,
                  ),
                if (premiumSeats.isNotEmpty)
                  _SummaryRow(
                    label:
                        '${premiumSeats.length}× Preferente (${premiumSeats.join(', ')})',
                    value:
                        '\$${premiumSeats.length * (_room.price + _room.premiumSurcharge)} MXN',
                    isDark: isDark,
                  ),
                Divider(color: border),
                _SummaryRow(
                  label: 'Total a pagar',
                  value: '\$$_totalPrice MXN',
                  highlight: true,
                  isDark: isDark,
                ),
              ],
            ),
          ),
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

  Widget _buildBookedState(DigitalTicket ticket, bool isDark) {
    final ink = isDark ? Colors.white : AppColors.lightText;
    final muted = isDark ? const Color(0xFFAAA4B0) : AppColors.lightMuted;
    final statusText = switch (ticket.emailStatus) {
      'sending' => 'Enviando boleto por correo…',
      'sent' => 'Boleto enviado a ${widget.customerEmail}',
      _ =>
        'No se pudo enviar el correo: ${ticket.emailError ?? 'revisa la configuración del servidor'}',
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        children: [
          const Text(
            'BOLETO LISTO',
            style: TextStyle(
              color: AppColors.accent,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '¡Tu noche de cine está lista!',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(color: ink),
          ),
          const SizedBox(height: 6),
          Text(
            'Pago de prueba aprobado por \$${ticket.total} MXN. Referencia ${ticket.payment.reference}. No se realizó ningún cargo.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Text(
            statusText,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isDark ? const Color(0xFFFFB4BF) : AppColors.accent,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (ticket.emailStatus == 'failed') ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _resendEmail,
              child: const Text('Reintentar envío'),
            ),
          ],
          const SizedBox(height: 14),
          TicketCarousel(tickets: [ticket], darkStage: isDark),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text(
                'Volver a taquilla',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoneChip extends StatelessWidget {
  final String label;
  final String? range;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _ZoneChip({
    required this.label,
    this.range,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? AppColors.accent.withValues(alpha: isDark ? 0.24 : 0.14)
        : (isDark ? const Color(0xFF1D1A22) : Colors.white);
    final border = selected
        ? AppColors.accent
        : (isDark
            ? Colors.white.withValues(alpha: 0.14)
            : AppColors.lightBorder);
    final textColor = selected
        ? (isDark ? Colors.white : AppColors.accent)
        : (isDark ? const Color(0xFFD6CEDB) : AppColors.lightText);

    return CinemaPressable(
      onTap: onTap,
      pressedScale: 0.94,
      child: AnimatedContainer(
        duration: CinemaMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          color: bg,
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (range != null && range!.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                range!,
                style: TextStyle(
                  color: selected
                      ? AppColors.accent
                      : (isDark
                          ? const Color(0xFF9F96A6)
                          : AppColors.lightMuted),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final Color? borderColor;
  final String label;
  final bool isDark;

  const _LegendItem({
    required this.color,
    this.borderColor,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(
              color: borderColor ??
                  (isDark
                      ? Colors.white.withValues(alpha: 0.28)
                      : Colors.black.withValues(alpha: 0.22)),
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: isDark ? const Color(0xFFAAA2AE) : AppColors.lightMuted,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  final bool isDark;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.highlight = false,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final ink = isDark ? Colors.white : AppColors.lightText;
    final muted = isDark ? const Color(0xFFA79FAC) : AppColors.lightMuted;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: highlight ? ink : muted,
                fontSize: highlight ? 13 : 12,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: highlight
                    ? (isDark ? const Color(0xFFFF7A87) : AppColors.accent)
                    : ink,
                fontSize: highlight ? 14 : 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

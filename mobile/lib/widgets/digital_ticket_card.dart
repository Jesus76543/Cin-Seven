import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../core/config/app_config.dart';
import '../core/motion/cinema_motion.dart';
import '../models/cinema.dart';
import 'demo_qr_painter.dart';

class DigitalTicketCard extends StatefulWidget {
  final DigitalTicket ticket;
  final bool active;
  final VoidCallback? onTap;

  const DigitalTicketCard({
    super.key,
    required this.ticket,
    this.active = true,
    this.onTap,
  });

  @override
  State<DigitalTicketCard> createState() => _DigitalTicketCardState();
}

class _DigitalTicketCardState extends State<DigitalTicketCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sheenController;

  @override
  void initState() {
    super.initState();
    _sheenController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant DigitalTicketCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    if (!widget.active || CinemaMotion.reducedMotion(context)) {
      _sheenController.stop();
      _sheenController.value = 0;
    } else if (!_sheenController.isAnimating) {
      _sheenController.repeat();
    }
  }

  @override
  void dispose() {
    _sheenController.dispose();
    super.dispose();
  }

  String _formatCheckedInTime(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  void _openTicketDetailsSheet() {
    final ticket = widget.ticket;
    final usedTime = _formatCheckedInTime(ticket.checkedInAt);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1F1654), Color(0xFF120B33)],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.16),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x99000000),
                blurRadius: 32,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 16),
              if (ticket.isUsed) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: const Color(0xFF34D399).withValues(alpha: 0.7),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        color: Color(0xFF34D399),
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        usedTime.isNotEmpty
                            ? 'BOLETO REGISTRADO · CADUCADO ($usedTime)'
                            : 'BOLETO REGISTRADO · QR CADUCADO',
                        style: const TextStyle(
                          color: Color(0xFF6EE7B7),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Text(
                ticket.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${ticket.venueShort} · ${ticket.hall} · ${ticket.format}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),
              Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: ticket.isUsed ? 0.24 : 1.0,
                    child: Container(
                      width: 176,
                      height: 176,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF9C4DF4)
                                .withValues(alpha: 0.35),
                            blurRadius: 24,
                          ),
                        ],
                      ),
                      child: CustomPaint(
                        painter: DemoQrPainter(value: ticket.code),
                      ),
                    ),
                  ),
                  if (ticket.isUsed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF065F46),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFF34D399),
                          width: 1.5,
                        ),
                      ),
                      child: const Text(
                        'REGISTRADO',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'BOLETO ${ticket.code}',
                style: const TextStyle(
                  color: Color(0xFFE0CCFF),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${formatScreeningDate(ticket.date)} · ${ticket.time} · Asientos ${ticket.seats.join(', ')} · \$${ticket.total} MXN',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 11.5,
                ),
              ),
              if (ticket.venueAddress.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  ticket.venueAddress,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 10.5,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  ({String rowLabel, String seatsLabel}) _formatRowAndSeats(
    List<String> seats,
  ) {
    if (seats.isEmpty) return (rowLabel: '—', seatsLabel: '—');
    final rows = <String>{};
    final nums = <String>[];
    final pattern = RegExp(r'^([A-Za-z]+)(\d+)$');
    for (final s in seats) {
      final trimmed = s.trim();
      if (trimmed.isEmpty) continue;
      final match = pattern.firstMatch(trimmed);
      if (match != null) {
        rows.add(match.group(1)!.toUpperCase());
        nums.add(match.group(2)!);
      } else {
        nums.add(trimmed);
      }
    }
    if (rows.length == 1) {
      return (rowLabel: rows.first, seatsLabel: nums.join(', '));
    }
    if (rows.isNotEmpty) {
      return (rowLabel: rows.join(', '), seatsLabel: seats.join(', '));
    }
    return (rowLabel: '—', seatsLabel: seats.join(', '));
  }

  @override
  Widget build(BuildContext context) {
    final ticket = widget.ticket;
    final active = widget.active;
    final posterUrl = AppConfig.tmdbImageUrl(ticket.poster);
    const artHeight = 268.0;
    final seatInfo = _formatRowAndSeats(ticket.seats);

    return CinemaPressable(
      onTap: active ? _openTicketDetailsSheet : widget.onTap,
      pressedScale: 0.975,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: active ? 0.52 : 0.34),
              blurRadius: active ? 32 : 18,
              offset: const Offset(0, 16),
            ),
            if (active)
              const BoxShadow(
                color: Color(0x52A83DFF),
                blurRadius: 34,
                spreadRadius: -4,
              ),
          ],
        ),
        child: ClipPath(
          clipper: const _TicketNotchClipper(notchY: artHeight, radius: 19),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: const Color(0xFFE5DCF5),
            ),
            child: Stack(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Póster limpio a sangre completa en la parte superior
                    SizedBox(
                      height: artHeight,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (posterUrl.isNotEmpty)
                            CachedNetworkImage(
                              imageUrl: posterUrl,
                              fit: BoxFit.cover,
                              alignment: const Alignment(0, -0.25),
                            )
                          else
                            Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF4A148C),
                                    Color(0xFF1A237E),
                                    Color(0xFFE91E63),
                                  ],
                                ),
                              ),
                            ),
                          // Degradado inferior suave para fundir con el talón
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                stops: [0.0, 0.24],
                                colors: [
                                  Color(0xCC120A29),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                          if (ticket.isUsed)
                            Positioned(
                              top: 12,
                              right: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xE6065F46),
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                    color: const Color(0xFF34D399),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified_rounded,
                                      size: 13,
                                      color: Color(0xFF6EE7B7),
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'REGISTRADO',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.9,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          // Título discreto solo si no hay póster
                          if (posterUrl.isEmpty)
                            Positioned(
                              left: 18,
                              right: 18,
                              bottom: 16,
                              child: Text(
                                ticket.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Talón inferior estilo boleto móvil con código QR
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFECE4FA),
                            Color(0xFFDCD1F2),
                          ],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _InlineTicketFact(
                                  label: 'Fecha:',
                                  value: formatScreeningDate(ticket.date),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _InlineTicketFact(
                                  label: 'Hora:',
                                  value: ticket.time,
                                  alignEnd: true,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _InlineTicketFact(
                                  label: 'Fila:',
                                  value: seatInfo.rowLabel,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _InlineTicketFact(
                                  label: 'Asientos:',
                                  value: seatInfo.seatsLabel,
                                  alignEnd: true,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0x1F2B2042),
                              ),
                            ),
                            child: Row(
                              children: [
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Opacity(
                                      opacity: ticket.isUsed ? 0.28 : 1.0,
                                      child: Container(
                                        width: 68,
                                        height: 68,
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: const Color(0x1A2B2042),
                                          ),
                                        ),
                                        child: CustomPaint(
                                          painter: DemoQrPainter(
                                            value: ticket.code,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (ticket.isUsed)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF065F46),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: const Text(
                                          'USADO',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 8,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ticket.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF1F1633),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${ticket.venueShort} · ${ticket.hall}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF5A4C78),
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        ticket.code,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF39295B),
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.9,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        ticket.isUsed
                                            ? 'Registrado · QR caducado'
                                            : 'Toca para ampliar QR',
                                        style: TextStyle(
                                          color: ticket.isUsed
                                              ? const Color(0xFF059669)
                                              : const Color(0xFF7B6C99),
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Borde sutil luminoso en la carta activa
                if (active)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                            width: 1.1,
                          ),
                        ),
                      ),
                    ),
                  ),

                // Reflejo holográfico diagonal sutil sobre el boleto activo
                if (active && !CinemaMotion.reducedMotion(context))
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _sheenController,
                        builder: (_, _) {
                          final raw = _sheenController.value;
                          if (raw > 0.35) return const SizedBox.shrink();
                          final t = raw / 0.35;
                          final pos = -1.5 + t * 3.0;
                          return DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment(pos - 0.5, -1.0),
                                end: Alignment(pos + 0.5, 1.0),
                                colors: [
                                  Colors.transparent,
                                  Colors.white.withValues(alpha: 0.14),
                                  Colors.transparent,
                                ],
                                stops: const [0.35, 0.5, 0.65],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineTicketFact extends StatelessWidget {
  final String label;
  final String value;
  final bool alignEnd;

  const _InlineTicketFact({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: const TextStyle(
              color: Color(0xFF2B2042),
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(
              color: Color(0xFF473A63),
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: alignEnd ? TextAlign.end : TextAlign.start,
    );
  }
}

class _TicketNotchClipper extends CustomClipper<Path> {
  final double notchY;
  final double radius;

  const _TicketNotchClipper({required this.notchY, this.radius = 19.0});

  @override
  Path getClip(Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(24),
        ),
      );
    final leftNotch = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, notchY), radius: radius));
    final rightNotch = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(size.width, notchY), radius: radius),
      );
    return Path.combine(
      PathOperation.difference,
      Path.combine(PathOperation.difference, path, leftNotch),
      rightNotch,
    );
  }

  @override
  bool shouldReclip(covariant _TicketNotchClipper oldClipper) =>
      oldClipper.notchY != notchY || oldClipper.radius != radius;
}

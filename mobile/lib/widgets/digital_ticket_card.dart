import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../core/config/app_config.dart';
import '../core/motion/cinema_motion.dart';
import '../core/theme/app_theme.dart';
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

  @override
  Widget build(BuildContext context) {
    final ticket = widget.ticket;
    final active = widget.active;
    final posterUrl = AppConfig.tmdbImageUrl(ticket.poster);
    const artHeight = 235.0;

    return CinemaPressable(
      onTap: widget.onTap,
      pressedScale: 0.975,
      child: ClipPath(
        clipper: const _TicketNotchClipper(notchY: artHeight),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0x5CF495FF),
            ),
            color: AppColors.ticketPaper,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: active ? 0.5 : 0.32),
                blurRadius: active ? 32 : 20,
                offset: const Offset(0, 14),
              ),
              if (active)
                const BoxShadow(
                  color: Color(0x45EC4497),
                  blurRadius: 28,
                ),
            ],
          ),
          child: Stack(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: artHeight,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (posterUrl.isNotEmpty)
                          CachedNetworkImage(
                            imageUrl: posterUrl,
                            fit: BoxFit.cover,
                            alignment: const Alignment(0, -0.3),
                          )
                        else
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF3C103D),
                                  Color(0xFF111A53),
                                  Color(0xFFE52D4C),
                                ],
                              ),
                            ),
                          ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              stops: [0.0, 0.65],
                              colors: [Color(0xCC07080C), Colors.transparent],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text.rich(
                                    TextSpan(
                                      text: 'CIN ',
                                      children: [
                                        TextSpan(
                                          text: 'SEVEN',
                                          style: TextStyle(
                                              color: Color(0xFFFF679B)),
                                        ),
                                      ],
                                    ),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.7,
                                    ),
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    'TAQUILLA',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 2.2,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                ticket.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  height: 1.05,
                                  letterSpacing: -0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFBF8FF), AppColors.ticketPaperAlt],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _TicketFact(
                                label: 'FECHA',
                                value: formatScreeningDate(ticket.date),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _TicketFact(
                                label: 'HORA',
                                value: ticket.time,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _TicketFact(
                                label: 'COMPLEJO · SALA',
                                value: '${ticket.venueShort} · ${ticket.hall}',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _TicketFact(
                                label: 'ASIENTOS',
                                value: ticket.seats.join(', '),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${ticket.format} · \$${ticket.total} MXN',
                          style: const TextStyle(
                            color: Color(0xFF493752),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (ticket.venueAddress.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            ticket.venueAddress,
                            style: const TextStyle(
                              color: AppColors.ticketMuted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0x1F201529),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 68,
                                height: 68,
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: const Color(0x1F201529),
                                  ),
                                ),
                                child: CustomPaint(
                                  painter: DemoQrPainter(value: ticket.code),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'BOLETO DIGITAL',
                                      style: TextStyle(
                                        color: Color(0xFF261B2F),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.7,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    const Text(
                                      'Código de referencia · no valida entrada',
                                      style: TextStyle(
                                        color: AppColors.ticketMuted,
                                        fontSize: 9,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'BOLETO ${ticket.code}',
                                      style: const TextStyle(
                                        color: Color(0xFF493752),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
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
              // Reflejo holográfico diagonal sutil sobre el boleto activo
              if (active && !CinemaMotion.reducedMotion(context))
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _sheenController,
                      builder: (_, _) {
                        // Barrido rápido en el primer 35% del ciclo y pausa elegante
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
                                Colors.white.withValues(alpha: 0.16),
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
    );
  }
}

class _TicketFact extends StatelessWidget {
  final String label;
  final String value;

  const _TicketFact({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF8E8499),
            fontSize: 8,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF22182C),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _TicketNotchClipper extends CustomClipper<Path> {
  final double notchY;

  const _TicketNotchClipper({required this.notchY});

  @override
  Path getClip(Size size) {
    const r = 16.0;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(18),
        ),
      );
    final leftNotch = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, notchY), radius: r));
    final rightNotch = Path()
      ..addOval(Rect.fromCircle(center: Offset(size.width, notchY), radius: r));
    return Path.combine(
      PathOperation.difference,
      Path.combine(PathOperation.difference, path, leftNotch),
      rightNotch,
    );
  }

  @override
  bool shouldReclip(covariant _TicketNotchClipper oldClipper) =>
      oldClipper.notchY != notchY;
}

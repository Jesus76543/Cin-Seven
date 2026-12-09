import 'package:material_ui/material_ui.dart';
import '../core/motion/cinema_motion.dart';
import '../models/cinema.dart';
import 'digital_ticket_card.dart';

class TicketCarousel extends StatefulWidget {
  final List<DigitalTicket> tickets;
  final bool darkStage;
  final ValueChanged<int>? onActiveIndexChanged;

  const TicketCarousel({
    super.key,
    required this.tickets,
    this.darkStage = true,
    this.onActiveIndexChanged,
  });

  @override
  State<TicketCarousel> createState() => _TicketCarouselState();
}

class _TicketCarouselState extends State<TicketCarousel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _snapController;
  Animation<double>? _snapAnimation;
  double _currentPage = 0.0;
  int _activeIndex = 0;
  double _dragStartPage = 0.0;
  double _dragAccumDx = 0.0;

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    )..addListener(() {
        final anim = _snapAnimation;
        if (anim != null && mounted) {
          setState(() => _currentPage = anim.value);
        }
      });
  }

  @override
  void didUpdateWidget(covariant TicketCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tickets.length != oldWidget.tickets.length) {
      final maxIdx =
          widget.tickets.isEmpty ? 0 : widget.tickets.length - 1;
      if (_activeIndex > maxIdx) {
        _activeIndex = maxIdx;
        _currentPage = maxIdx.toDouble();
      }
    }
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (widget.tickets.isEmpty) return;
    final target = index.clamp(0, widget.tickets.length - 1);
    final changed = _activeIndex != target;
    _activeIndex = target;
    if (changed) {
      widget.onActiveIndexChanged?.call(target);
    }
    _snapController.stop();
    _snapAnimation = Tween<double>(
      begin: _currentPage,
      end: target.toDouble(),
    ).animate(
      CurvedAnimation(parent: _snapController, curve: Curves.easeOutCubic),
    );
    _snapController.forward(from: 0);
  }

  void _onDragStart(DragStartDetails details) {
    if (widget.tickets.length <= 1) return;
    _snapController.stop();
    _dragStartPage = _currentPage;
    _dragAccumDx = 0.0;
  }

  void _onDragUpdate(DragUpdateDetails details, double cardWidth) {
    if (widget.tickets.length <= 1) return;
    _dragAccumDx += details.delta.dx;
    final maxPage = (widget.tickets.length - 1).toDouble();
    final raw = _dragStartPage - (_dragAccumDx / (cardWidth * 0.85));
    // Pequeña resistencia elástica en los extremos
    final next = raw < 0
        ? raw * 0.25
        : raw > maxPage
            ? maxPage + (raw - maxPage) * 0.25
            : raw;
    setState(() => _currentPage = next);
  }

  void _onDragEnd(DragEndDetails details) {
    if (widget.tickets.length <= 1) return;
    final velocity = details.primaryVelocity ?? 0.0;
    int target = _currentPage.round();
    if (velocity < -320) {
      target = _activeIndex + 1;
    } else if (velocity > 320) {
      target = _activeIndex - 1;
    }
    _goTo(target);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tickets.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FloatingIcon(
              child: Icon(
                Icons.confirmation_number_outlined,
                size: 42,
                color: Color(0xFFB388FF),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Aún no tienes boletos',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: widget.darkStage ? Colors.white : null,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Elige una película de cartelera o preventa para reservar tus asientos.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: widget.darkStage
                        ? Colors.white.withValues(alpha: 0.72)
                        : null,
                  ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final cardWidth = (maxWidth * 0.68).clamp(225.0, 276.0);

        // Ordenar índices visibles por distancia al centro (más lejanos primero,
        // carta activa al final para pintarse siempre encima).
        final visibleIndices = <int>[];
        for (int i = 0; i < widget.tickets.length; i++) {
          if ((i - _currentPage).abs() <= 2.2) {
            visibleIndices.add(i);
          }
        }
        visibleIndices.sort(
          (a, b) => (b - _currentPage).abs().compareTo((a - _currentPage).abs()),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragStart: _onDragStart,
              onHorizontalDragUpdate: (d) => _onDragUpdate(d, cardWidth),
              onHorizontalDragEnd: _onDragEnd,
              child: SizedBox(
                height: 468,
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    for (final index in visibleIndices)
                      _buildFannedCard(
                        index: index,
                        cardWidth: cardWidth,
                      ),
                  ],
                ),
              ),
            ),
            if (widget.tickets.length > 1) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(widget.tickets.length, (index) {
                  final isCurrent = index == _activeIndex;
                  return GestureDetector(
                    onTap: () => _goTo(index),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 6,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        width: isCurrent ? 8.5 : 6.5,
                        height: isCurrent ? 8.5 : 6.5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isCurrent
                              ? (widget.darkStage
                                  ? Colors.white
                                  : const Color(0xFF5B2DF2))
                              : (widget.darkStage
                                  ? const Color(0xFF4C439E)
                                  : const Color(0x555B2DF2)),
                          boxShadow: isCurrent
                              ? [
                                  BoxShadow(
                                    color: (widget.darkStage
                                            ? Colors.white
                                            : const Color(0xFF5B2DF2))
                                        .withValues(alpha: 0.65),
                                    blurRadius: 8,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildFannedCard({
    required int index,
    required double cardWidth,
  }) {
    final delta = index - _currentPage;
    final absDelta = delta.abs().clamp(0.0, 2.0);
    final isCenter = absDelta < 0.35;

    // Abanico fiel a la referencia: cartas laterales asomándose detrás e inclinadas
    final dx = delta * (cardWidth * 0.25);
    final dy = absDelta * 14.0;
    final angle = delta * 0.165; // ~9.5 grados
    final scale = (1.0 - absDelta * 0.13).clamp(0.78, 1.0);
    final opacity = (1.0 - (absDelta - 1.0).clamp(0.0, 1.0) * 0.75).clamp(0.0, 1.0);

    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(dx, dy),
        child: Transform.rotate(
          angle: angle,
          alignment: Alignment.bottomCenter,
          child: Transform.scale(
            scale: scale,
            child: SizedBox(
              width: cardWidth,
              child: DigitalTicketCard(
                ticket: widget.tickets[index],
                active: isCenter,
                onTap: () => _goTo(index),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

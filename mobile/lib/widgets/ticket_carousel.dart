import 'package:material_ui/material_ui.dart';
import '../core/motion/cinema_motion.dart';
import '../core/theme/app_theme.dart';
import '../models/cinema.dart';
import 'digital_ticket_card.dart';

class TicketCarousel extends StatefulWidget {
  final List<DigitalTicket> tickets;

  const TicketCarousel({super.key, required this.tickets});

  @override
  State<TicketCarousel> createState() => _TicketCarouselState();
}

class _TicketCarouselState extends State<TicketCarousel> {
  late PageController _pageController;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.86);
  }

  @override
  void didUpdateWidget(covariant TicketCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tickets.length != oldWidget.tickets.length &&
        _activeIndex >= widget.tickets.length) {
      _activeIndex = 0;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (widget.tickets.isEmpty) return;
    final target = (index + widget.tickets.length) % widget.tickets.length;
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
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
                size: 38,
                color: Color(0xFFDF4D91),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Aún no tienes boletos',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Elige una película de cartelera o preventa para reservar tus asientos.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 500,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.tickets.length,
            onPageChanged: (idx) => setState(() => _activeIndex = idx),
            itemBuilder: (context, index) {
              return AnimatedBuilder(
                animation: _pageController,
                builder: (context, child) {
                  var delta = 0.0;
                  if (_pageController.position.haveDimensions) {
                    delta = index - (_pageController.page ?? _activeIndex.toDouble());
                  } else {
                    delta = (index - _activeIndex).toDouble();
                  }
                  final scale = (1 - (delta.abs() * 0.08)).clamp(0.88, 1.0);
                  final angle = delta * -0.05;
                  return Center(
                    child: Transform.rotate(
                      angle: angle,
                      child: Transform.scale(
                        scale: scale,
                        child: child,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: DigitalTicketCard(
                    ticket: widget.tickets[index],
                    active: index == _activeIndex,
                    onTap: () => _goTo(index),
                  ),
                ),
              );
            },
          ),
        ),
        if (widget.tickets.length > 1) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.outlined(
                onPressed: () => _goTo(_activeIndex - 1),
                icon: const Icon(Icons.arrow_back, size: 18),
                tooltip: 'Boleto anterior',
                style: IconButton.styleFrom(
                  side: BorderSide(color: AppColors.accent.withValues(alpha: 0.4)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  '${_activeIndex + 1} / ${widget.tickets.length}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              IconButton.outlined(
                onPressed: () => _goTo(_activeIndex + 1),
                icon: const Icon(Icons.arrow_forward, size: 18),
                tooltip: 'Boleto siguiente',
                style: IconButton.styleFrom(
                  side: BorderSide(color: AppColors.accent.withValues(alpha: 0.4)),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

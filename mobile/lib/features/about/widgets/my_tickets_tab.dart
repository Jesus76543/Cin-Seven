import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/config/app_config.dart';
import '../../../core/motion/cinema_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/cinema.dart';
import '../../../services/home_widget_service.dart';
import '../../../state/ticket_office_state.dart';
import '../../../widgets/ticket_carousel.dart';
import '../../auth/auth_sheet.dart';
import 'home_widget_preview_sheet.dart';

class MyTicketsTab extends StatefulWidget {
  final bool loggedIn;
  final List<DigitalTicket> tickets;

  const MyTicketsTab({
    super.key,
    required this.loggedIn,
    required this.tickets,
  });

  @override
  State<MyTicketsTab> createState() => _MyTicketsTabState();
}

class _MyTicketsTabState extends State<MyTicketsTab> {
  int _activeTicketIndex = 0;

  @override
  Widget build(BuildContext context) {
    if (!widget.loggedIn) {
      return Center(
        key: const ValueKey('mycinema-tickets-guest'),
        child: CinemaReveal(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingIcon(
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.accent.withValues(alpha: 0.12),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Icon(
                      Icons.confirmation_number_outlined,
                      color: AppColors.accent,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'TU COLECCIÓN DIGITAL',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Inicia sesión para ver tus boletos',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Tus entradas digitales con código QR y los detalles de tu función aparecerán aquí.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                CinemaPressable(
                  onTap: () => showAuthSheet(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Text(
                      'Iniciar sesión',
                      style: TextStyle(
                        color: Color(0xFF111111),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final tickets = widget.tickets;
    final safeIdx =
        tickets.isEmpty ? 0 : _activeTicketIndex.clamp(0, tickets.length - 1);
    final activePosterUrl = tickets.isNotEmpty
        ? AppConfig.tmdbImageUrl(tickets[safeIdx].poster)
        : '';

    return ClipRect(
      key: const ValueKey('mycinema-tickets-auth'),
      child: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF141036),
                    Color(0xFF21124A),
                    Color(0xFF100B26),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 520),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: activePosterUrl.isNotEmpty
                  ? SizedBox.expand(
                      key: ValueKey(activePosterUrl),
                      child: ImageFiltered(
                        imageFilter: ui.ImageFilter.blur(
                          sigmaX: 46,
                          sigmaY: 46,
                          tileMode: TileMode.mirror,
                        ),
                        child: Transform.scale(
                          scale: 1.25,
                          child: CachedNetworkImage(
                            imageUrl: activePosterUrl,
                            fit: BoxFit.cover,
                            color: Colors.black.withValues(alpha: 0.24),
                            colorBlendMode: BlendMode.darken,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(key: ValueKey('no-poster-bg')),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.28, 0.72, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: 0.56),
                      Colors.black.withValues(alpha: 0.22),
                      Colors.black.withValues(alpha: 0.28),
                      Colors.black.withValues(alpha: 0.68),
                    ],
                  ),
                ),
              ),
            ),
          ),
          RefreshIndicator(
            color: Colors.white,
            backgroundColor: const Color(0xFF1A1438),
            onRefresh: () => context.read<TicketOfficeState>().syncMyTickets(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 36),
              children: [
                const Center(
                  child: Text(
                    'Boleto Móvil',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      shadows: [
                        Shadow(color: Color(0x66000000), blurRadius: 12),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 272),
                    child: Text(
                      'Después de comprar tu boleto, simplemente escanea el código QR para acceder a la película.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.84),
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w400,
                        shadows: const [
                          Shadow(color: Color(0x66000000), blurRadius: 10),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TicketCarousel(
                  tickets: tickets,
                  darkStage: true,
                  onActiveIndexChanged: (idx) {
                    if (mounted && _activeTicketIndex != idx) {
                      setState(() => _activeTicketIndex = idx);
                    }
                  },
                ),
                if (HomeWidgetService.isSupported) ...[
                  const SizedBox(height: 18),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          showHomeWidgetPreviewSheet(context, tickets),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.black.withValues(alpha: 0.26),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 11,
                        ),
                      ),
                      icon: const Icon(Icons.widgets_outlined, size: 17),
                      label: const Text('Vista previa y añadir widget'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

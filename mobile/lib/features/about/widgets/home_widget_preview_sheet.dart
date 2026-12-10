import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/config/app_config.dart';
import '../../../core/motion/cinema_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/cinema.dart';
import '../../../models/media_item.dart';
import '../../../services/home_widget_service.dart';
import '../../../state/app_state.dart';
import '../../../state/ticket_office_state.dart';
import '../../../widgets/demo_qr_painter.dart';

Future<void> showHomeWidgetPreviewSheet(
  BuildContext context,
  List<DigitalTicket> userTickets,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _WidgetPreviewSheet(userTickets: userTickets),
  );
}

class _WidgetPreviewSheet extends StatefulWidget {
  final List<DigitalTicket> userTickets;

  const _WidgetPreviewSheet({required this.userTickets});

  @override
  State<_WidgetPreviewSheet> createState() => _WidgetPreviewSheetState();
}

class _WidgetPreviewSheetState extends State<_WidgetPreviewSheet> {
  late bool _showReleaseMode;

  @override
  void initState() {
    super.initState();
    final today = dateKey(DateTime.now());
    final hasTodayTicket = widget.userTickets.any((t) => t.date == today);
    _showReleaseMode = !hasTodayTicket;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppState>().isDark;
    final officeState = context.watch<TicketOfficeState>();
    final bg = isDark ? const Color(0xFF14131A) : const Color(0xFFFBFAFF);
    final ink = isDark ? Colors.white : AppColors.lightText;
    final muted = isDark ? const Color(0xFFA79FAC) : AppColors.lightMuted;

    final today = dateKey(DateTime.now());
    final todayTicket = widget.userTickets.cast<DigitalTicket?>().firstWhere(
          (t) => t?.date == today,
          orElse: () =>
              widget.userTickets.isNotEmpty ? widget.userTickets.first : null,
        );
    final MediaItem? featuredMovie = officeState.presaleMovies.isNotEmpty
        ? officeState.presaleMovies.first
        : (officeState.nowPlaying.isNotEmpty
            ? officeState.nowPlaying.first
            : null);
    final posterUrl = AppConfig.tmdbImageUrl(
      featuredMovie?.posterPath,
      size: 'w342',
    );

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        MediaQuery.of(context).padding.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.widgets_outlined,
                  size: 18, color: AppColors.accent),
              const SizedBox(width: 8),
              Text(
                'Vista previa del widget',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: ink, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close, color: muted),
              ),
            ],
          ),
          Text(
            'Así se verá en la pantalla de inicio de tu celular según si tienes función hoy o un nuevo estreno.',
            style: TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: 14),
          CinemaSegmentedToggle(
            leftLabel: 'Con boleto hoy',
            rightLabel: 'Sin boletos (Estreno)',
            leftIcon: Icons.qr_code_2_rounded,
            rightIcon: Icons.local_movies_outlined,
            isRightSelected: _showReleaseMode,
            onChanged: (val) => setState(() => _showReleaseMode = val),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF231D2B), Color(0xFF100E15)]
                    : const [Color(0xFFE7E2EE), Color(0xFFD6CEE0)],
              ),
            ),
            child: AnimatedSwitcher(
              duration: CinemaMotion.fast,
              child: _showReleaseMode
                  ? _buildReleasePreviewCard(featuredMovie, posterUrl)
                  : _buildTicketPreviewCard(todayTicket),
            ),
          ),
          const SizedBox(height: 18),
          CinemaPressable(
            onTap: () async {
              final ok = await HomeWidgetService.requestPinWidget();
              if (!context.mounted) return;
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Confirma para fijar el widget de CIN SEVEN en tu pantalla de inicio.'
                        : 'Mantén presionada tu pantalla de inicio → Widgets → CIN SEVEN.',
                  ),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: const LinearGradient(
                  colors: [Color(0xFFEF3449), Color(0xFFA3162D)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Text(
                'Fijar widget en mi inicio',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketPreviewCard(DigitalTicket? ticket) {
    final title = ticket?.title ?? 'Tu próxima función';
    final subtitle = ticket != null
        ? '${ticket.venueShort} · ${ticket.hall} · ${ticket.time}'
        : 'Reforma · Sala IMAX · 19:30';
    final details = ticket != null
        ? 'Asientos: ${ticket.seats.join(', ')} · ${ticket.code}'
        : 'Asientos: E5, E6 · CS7A9K';
    final code = ticket?.code ?? 'CS7A9K';

    return Container(
      key: const ValueKey('widget-preview-ticket'),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E131B), Color(0xFF0B0A0F)],
        ),
        border: Border.all(color: const Color(0x55E12D39)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0x33E12D39),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: const Color(0x77E12D39)),
                  ),
                  child: const Text(
                    'HOY EN CIN SEVEN',
                    style: TextStyle(
                      color: Color(0xFFFF8893),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFFF9EA8),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  details,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFC2BAC7),
                    fontSize: 10.5,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFEF3449), Color(0xFFA9182F)],
                    ),
                  ),
                  child: const Text(
                    'Mostrar QR',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 96,
            height: 112,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 82,
                  height: 82,
                  child: CustomPaint(painter: DemoQrPainter(value: code)),
                ),
                const SizedBox(height: 2),
                Text(
                  code,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF17121D),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReleasePreviewCard(MediaItem? movie, String posterUrl) {
    final title = movie?.displayTitle ?? 'Próximo gran estreno';
    final vote = movie?.voteAverage ?? 0.0;
    final subtitle = vote > 0
        ? 'Cartelera activa · ★ ${vote.toStringAsFixed(1)}'
        : 'Sin boletos para hoy · Cartelera activa';
    final overview = (movie?.overview ?? '').trim().isNotEmpty
        ? movie!.overview!.trim()
        : 'Explora los estrenos más esperados y reserva tus asientos en 3D.';

    return Container(
      key: const ValueKey('widget-preview-release'),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E131B), Color(0xFF0B0A0F)],
        ),
        border: Border.all(color: const Color(0x55E12D39)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0x33E12D39),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: const Color(0x77E12D39)),
                  ),
                  child: const Text(
                    'NUEVO ESTRENO',
                    style: TextStyle(
                      color: Color(0xFFFF8893),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFFF9EA8),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  overview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFC2BAC7),
                    fontSize: 10.5,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFEF3449), Color(0xFFA9182F)],
                    ),
                  ),
                  child: const Text(
                    'Ver en Taquilla',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: posterUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: posterUrl,
                    width: 82,
                    height: 112,
                    fit: BoxFit.cover,
                  )
                : Container(
                    width: 82,
                    height: 112,
                    color: const Color(0xFF28151C),
                    child: const Icon(
                      Icons.local_movies_outlined,
                      color: Colors.white54,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

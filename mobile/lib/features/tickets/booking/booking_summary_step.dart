import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/cinema.dart';
import '../../../models/media_item.dart';

class BookingSummaryStep extends StatelessWidget {
  final MediaItem movie;
  final bool presale;
  final CinemaVenue venue;
  final CinemaRoom room;
  final String date;
  final String time;
  final List<String> selectedSeats;
  final String customerEmail;
  final int totalPrice;
  final bool isDark;

  const BookingSummaryStep({
    super.key,
    required this.movie,
    required this.presale,
    required this.venue,
    required this.room,
    required this.date,
    required this.time,
    required this.selectedSeats,
    required this.customerEmail,
    required this.totalPrice,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final posterUrl = AppConfig.tmdbImageUrl(movie.posterPath, size: 'w342');
    final standardSeats = selectedSeats
        .where((s) => !room.premiumRows.contains(s[0]))
        .toList();
    final premiumSeats =
        selectedSeats.where((s) => room.premiumRows.contains(s[0])).toList();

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
                            presale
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
                            movie.displayTitle,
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
                            '${room.name} · ${room.format}',
                            style: TextStyle(color: muted, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(color: border),
                const SizedBox(height: 10),
                _SummaryRow(label: 'Complejo', value: venue.name, isDark: isDark),
                _SummaryRow(
                  label: 'Función',
                  value: '${formatScreeningDate(date)} · $time',
                  isDark: isDark,
                ),
                _SummaryRow(
                  label: 'Asientos (${selectedSeats.length})',
                  value: selectedSeats.join(', '),
                  highlight: true,
                  isDark: isDark,
                ),
                _SummaryRow(
                  label: 'Correo',
                  value: customerEmail,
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
                    value: '\$${standardSeats.length * room.price} MXN',
                    isDark: isDark,
                  ),
                if (premiumSeats.isNotEmpty)
                  _SummaryRow(
                    label:
                        '${premiumSeats.length}× Preferente (${premiumSeats.join(', ')})',
                    value:
                        '\$${premiumSeats.length * (room.price + room.premiumSurcharge)} MXN',
                    isDark: isDark,
                  ),
                Divider(color: border),
                _SummaryRow(
                  label: 'Total a pagar',
                  value: '\$$totalPrice MXN',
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

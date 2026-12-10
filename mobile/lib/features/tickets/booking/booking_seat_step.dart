import 'package:material_ui/material_ui.dart';
import '../../../core/motion/cinema_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/cinema.dart';
import '../../../models/media_item.dart';
import '../../../widgets/cinema_room_perspective.dart';

class BookingSeatStep extends StatelessWidget {
  final CinemaRoom room;
  final MediaItem movie;
  final List<SeatZone> seatZones;
  final String seatZoneId;
  final SeatZone activeZone;
  final List<String> selectedSeats;
  final List<String> takenSeats;
  final bool isDark;
  final ValueChanged<String> onSelectZone;
  final void Function(String seatId) onToggleSeat;

  const BookingSeatStep({
    super.key,
    required this.room,
    required this.movie,
    required this.seatZones,
    required this.seatZoneId,
    required this.activeZone,
    required this.selectedSeats,
    required this.takenSeats,
    required this.isDark,
    required this.onSelectZone,
    required this.onToggleSeat,
  });

  void _openSeatListSheet(BuildContext context) {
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
                    '${selectedSeats.length}/6',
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
                      for (final row in room.rows)
                        for (var num = 1; num <= room.seatsPerRow; num++)
                          Builder(
                            builder: (_) {
                              final id = '$row$num';
                              final selected = selectedSeats.contains(id);
                              final disabled = takenSeats.contains(id) ||
                                  (activeZone.id != 'all' &&
                                      !activeZone.rows.contains(row));
                              return InkWell(
                                onTap: disabled
                                    ? null
                                    : () {
                                        onToggleSeat(id);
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

  @override
  Widget build(BuildContext context) {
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
                        selected: seatZoneId == 'all',
                        isDark: isDark,
                        onTap: () => onSelectZone('all'),
                      ),
                      ...seatZones.map(
                        (z) => Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: _ZoneChip(
                            label: z.label,
                            range: z.rowRangeLabel,
                            selected: seatZoneId == z.id,
                            isDark: isDark,
                            onTap: () => onSelectZone(z.id),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _openSeatListSheet(context),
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
          Expanded(
            child: CinemaRoomPerspective(
              room: room,
              backdropPath: movie.backdropPath,
              posterPath: movie.posterPath,
              activeZone: activeZone,
              selectedSeats: selectedSeats,
              takenSeats: takenSeats,
              onToggleSeat: onToggleSeat,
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
              if (room.premiumSurcharge > 0)
                _LegendItem(
                  color: const Color(0xFF6B1E29),
                  borderColor: const Color(0xFFEB4B57),
                  label: 'Preferente +\$${room.premiumSurcharge}',
                  isDark: isDark,
                ),
            ],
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

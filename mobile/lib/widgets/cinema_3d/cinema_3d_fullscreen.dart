import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../models/cinema.dart';
import '../cinema_room_perspective.dart';

class FullscreenCinema3DModal extends StatefulWidget {
  final CinemaRoom room;
  final String? backdropPath;
  final String? posterPath;
  final SeatZone activeZone;
  final List<String> initialSelectedSeats;
  final List<String> takenSeats;
  final void Function(String seatId) onToggleSeat;

  const FullscreenCinema3DModal({
    super.key,
    required this.room,
    this.backdropPath,
    this.posterPath,
    required this.activeZone,
    required this.initialSelectedSeats,
    required this.takenSeats,
    required this.onToggleSeat,
  });

  @override
  State<FullscreenCinema3DModal> createState() =>
      _FullscreenCinema3DModalState();
}

class _FullscreenCinema3DModalState extends State<FullscreenCinema3DModal> {
  late List<String> _seats;

  @override
  void initState() {
    super.initState();
    _seats = List<String>.from(widget.initialSelectedSeats);
  }

  void _toggle(String seatId) {
    widget.onToggleSeat(seatId);
    setState(() {
      if (_seats.contains(seatId)) {
        _seats.remove(seatId);
      } else if (_seats.length < 6) {
        _seats.add(seatId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF08090E) : AppColors.lightBg;
    final barBg = isDark ? const Color(0xFF0D0D12) : AppColors.lightSurface;
    final textColor = isDark ? Colors.white : AppColors.lightText;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: barBg,
        foregroundColor: textColor,
        title: Text(
          'VISTA PREVIA 3D · ${widget.room.name.toUpperCase()}',
          style: TextStyle(
            color: textColor,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Listo',
              style: TextStyle(
                color: AppColors.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Expanded(
              child: CinemaRoomPerspective(
                room: widget.room,
                backdropPath: widget.backdropPath,
                posterPath: widget.posterPath,
                activeZone: widget.activeZone,
                selectedSeats: _seats,
                takenSeats: widget.takenSeats,
                onToggleSeat: _toggle,
                isFullscreen: true,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _seats.isEmpty
                      ? 'Toca cualquier butaca en el modelo 3D'
                      : 'Seleccionados: ${_seats.join(', ')}',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${_seats.length}/6',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

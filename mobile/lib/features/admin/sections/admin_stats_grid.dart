import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';

class AdminStatsGrid extends StatelessWidget {
  final Map<String, int> stats;
  final Color cardColor;
  final Color inkColor;

  const AdminStatsGrid({
    super.key,
    required this.stats,
    required this.cardColor,
    required this.inkColor,
  });

  String _statLabel(String key) {
    return switch (key) {
      'users' => 'USUARIOS',
      'employees' => 'EMPLEADOS',
      'pendingEmployees' => 'PENDIENTES',
      'tickets' => 'BOLETOS',
      'scannedTickets' => 'ESCANEADOS',
      'events' => 'EVENTOS',
      'cinemas' => 'COMPLEJOS',
      'reviews' => 'RESEÑAS',
      'halls' => 'SALAS',
      'screenings' => 'FUNCIONES',
      'movies' => 'PELÍCULAS',
      _ => key.toUpperCase(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final entry in stats.entries)
          Container(
            width: 105,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entry.value}',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  _statLabel(entry.key),
                  style: TextStyle(
                    color: inkColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

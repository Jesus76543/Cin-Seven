import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_state.dart';
import '../../state/ticket_office_state.dart';
import '../tickets/club_view.dart';
import 'widgets/about_info_tab.dart';
import 'widgets/my_tickets_tab.dart';

enum _MyCinemaTab { tickets, club, about }

/// Pestaña "Mi Cine": reúne Mis boletos, Club CIN SEVEN y Acerca de / Ajustes.
class AboutScreen extends StatefulWidget {
  final VoidCallback onExploreCatalog;
  final void Function(String comboId) onOpenConcessionsForCombo;

  const AboutScreen({
    super.key,
    required this.onExploreCatalog,
    required this.onOpenConcessionsForCombo,
  });

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  _MyCinemaTab _activeTab = _MyCinemaTab.tickets;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (context.read<AppState>().authUser != null) {
        context.read<TicketOfficeState>().syncMyTickets(silent: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final officeState = context.watch<TicketOfficeState>();
    final user = appState.authUser;
    final userTickets = officeState.ticketsForUser(user?.email);
    final isDark = appState.isDark;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.lightBorder;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0D0E13) : const Color(0xF5FAF9FC),
            border: Border(bottom: BorderSide(color: borderColor)),
          ),
          child: Row(
            children: [
              Expanded(
                child: _SectionTab(
                  label: userTickets.isNotEmpty
                      ? 'Mis boletos (${userTickets.length})'
                      : 'Mis boletos',
                  icon: Icons.confirmation_number_outlined,
                  active: _activeTab == _MyCinemaTab.tickets,
                  onTap: () {
                    setState(() => _activeTab = _MyCinemaTab.tickets);
                    if (user != null) {
                      context
                          .read<TicketOfficeState>()
                          .syncMyTickets(silent: true);
                    }
                  },
                ),
              ),
              Expanded(
                child: _SectionTab(
                  label: 'Club',
                  icon: Icons.stars_outlined,
                  active: _activeTab == _MyCinemaTab.club,
                  onTap: () => setState(() => _activeTab = _MyCinemaTab.club),
                ),
              ),
              Expanded(
                child: _SectionTab(
                  label: 'Acerca de',
                  icon: Icons.info_outline,
                  active: _activeTab == _MyCinemaTab.about,
                  onTap: () => setState(() => _activeTab = _MyCinemaTab.about),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: CinemaMotion.fast,
            switchInCurve: CinemaMotion.easeOut,
            child: switch (_activeTab) {
              _MyCinemaTab.tickets => MyTicketsTab(
                  loggedIn: user != null,
                  tickets: userTickets,
                ),
              _MyCinemaTab.club => ListView(
                  key: const ValueKey('mycinema-club'),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
                  children: [
                    ClubView(
                      onOpenConcessionsForCombo:
                          widget.onOpenConcessionsForCombo,
                    ),
                  ],
                ),
              _MyCinemaTab.about => AboutInfoTab(
                  onExploreCatalog: widget.onExploreCatalog,
                ),
            },
          ),
        ),
      ],
    );
  }
}

class _SectionTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _SectionTab({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = active
        ? (isDark ? Colors.white : AppColors.lightAccent)
        : (isDark ? const Color(0xFF9C9AA4) : const Color(0xFF696873));

    return CinemaPressable(
      onTap: onTap,
      pressedScale: 0.95,
      child: AnimatedContainer(
        duration: CinemaMotion.fast,
        curve: CinemaMotion.easeOut,
        padding: const EdgeInsets.only(bottom: 11, top: 4),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? AppColors.accent : Colors.transparent,
              width: 2.4,
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: active ? AppColors.accent : color),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 11.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_state.dart';
import '../../state/ticket_office_state.dart';
import '../../widgets/cin_seven_logo.dart';
import '../../widgets/ticket_carousel.dart';
import '../admin/admin_panel_screen.dart';
import '../auth/auth_sheet.dart';
import '../tickets/club_view.dart';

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
                  onTap: () =>
                      setState(() => _activeTab = _MyCinemaTab.tickets),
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
              _MyCinemaTab.tickets => _buildMyTicketsTab(
                  context,
                  user != null,
                  userTickets,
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
              _MyCinemaTab.about => _buildAboutTab(context, appState),
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMyTicketsTab(
    BuildContext context,
    bool loggedIn,
    List userTickets,
  ) {
    if (!loggedIn) {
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

    return RefreshIndicator(
      key: const ValueKey('mycinema-tickets-auth'),
      color: AppColors.accent,
      onRefresh: () => context.read<TicketOfficeState>().syncMyTickets(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 36),
        children: [
          const Center(
            child: Text(
              'TU COLECCIÓN',
              style: TextStyle(
                color: AppColors.accent,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.8,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              'Mis boletos',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          const SizedBox(height: 16),
          TicketCarousel(tickets: userTickets.cast()),
        ],
      ),
    );
  }

  Widget _buildAboutTab(BuildContext context, AppState appState) {
    final isDark = appState.isDark;
    final cardBg = isDark ? const Color(0xFF121217) : Colors.white;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.lightBorder;

    return ListView(
      key: const ValueKey('mycinema-about'),
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 36),
      children: [
        CinemaReveal(
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF1A1216), Color(0xFF09090B)]
                    : const [Colors.white, Color(0xFFF4F2F6)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CinSevenMark(size: 48),
                const SizedBox(height: 18),
                const Text(
                  'MÁS QUE UNA PELÍCULA',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                  ),
                ),
                const SizedBox(height: 8),
                Text.rich(
                  const TextSpan(
                    text: 'Un lugar para\n',
                    children: [
                      TextSpan(
                        text: 'vivir historias.',
                        style: TextStyle(color: AppColors.accent),
                      ),
                    ],
                  ),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontSize: 34,
                        height: 1.05,
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  'CIN SEVEN reúne películas, series y la emoción de una noche de cine en una sola experiencia. Descubre algo nuevo, prepara tus boletos y disfruta cada función a tu manera.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        height: 1.7,
                      ),
                ),
                const SizedBox(height: 18),
                CinemaPressable(
                  onTap: widget.onExploreCatalog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.arrow_forward,
                          size: 16,
                          color: Color(0xFF111111),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Explorar catálogo',
                          style: TextStyle(
                            color: Color(0xFF111111),
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        CinemaReveal(
          delay: CinemaMotion.organicStagger(1),
          child: _AboutPillar(
            kicker: '01 / DESCUBRE',
            title: 'Historias para cada momento',
            description:
                'Explora una selección de películas y series con información, géneros y avances.',
            borderColor: borderColor,
            backgroundColor: cardBg,
          ),
        ),
        const SizedBox(height: 12),
        CinemaReveal(
          delay: CinemaMotion.organicStagger(2),
          child: _AboutPillar(
            kicker: '02 / DISFRUTA',
            title: 'La experiencia del cine',
            description:
                'Elige funciones, selecciona butacas en perspectiva 3D y arma tu combo para la próxima salida.',
            borderColor: borderColor,
            backgroundColor: cardBg,
          ),
        ),
        const SizedBox(height: 12),
        CinemaReveal(
          delay: CinemaMotion.organicStagger(3),
          child: _AboutPillar(
            kicker: '03 / A TU MANERA',
            title: 'Tu espacio personal',
            description:
                'Guarda tus favoritos y encuentra rápido lo que quieres ver.',
            borderColor: borderColor,
            backgroundColor: cardBg,
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'APARIENCIA',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.accent,
                    ),
              ),
              const SizedBox(height: 10),
              CinemaSegmentedToggle(
                leftLabel: 'Modo oscuro',
                rightLabel: 'Modo claro',
                leftIcon: Icons.dark_mode_outlined,
                rightIcon: Icons.wb_sunny_outlined,
                isRightSelected: !isDark,
                onChanged: (wantsLight) {
                  if (wantsLight == isDark) appState.toggleTheme();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            CinemaPageRoute(builder: (_) => const AdminPanelScreen()),
          ),
          icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
          label: const Text('Panel Administrativo'),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            const CinSevenLogo(width: 105, height: 30),
            const Spacer(),
            Text(
              'Metadatos e imágenes · © TMDB',
              style:
                  Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Los metadatos e imágenes del catálogo son de TMDB. CIN SEVEN no está respaldado ni certificado por TMDB.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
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

class _AboutPillar extends StatelessWidget {
  final String kicker;
  final String title;
  final String description;
  final Color borderColor;
  final Color backgroundColor;

  const _AboutPillar({
    required this.kicker,
    required this.title,
    required this.description,
    required this.borderColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            kicker,
            style: const TextStyle(
              color: AppColors.accent,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 5),
          Text(
            description,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }
}

import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/config/app_config.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../models/cinema.dart';
import '../../models/media_item.dart';
import '../../services/home_widget_service.dart';
import '../../state/app_state.dart';
import '../../state/ticket_office_state.dart';
import '../../widgets/cin_seven_logo.dart';
import '../../widgets/demo_qr_painter.dart';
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
  int _activeTicketIndex = 0;

  Future<void> _editDisplayName(AppState appState) async {
    final controller = TextEditingController(text: appState.authUser?.displayName ?? '');
    var notificationsEnabled = appState.authUser?.profile?.preferences?['notificationsEnabled'] != false;
    final result = await showDialog<({String name, bool notifications})>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (context, refresh) => AlertDialog(
          title: const Text('Editar perfil'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: controller, autofocus: true, maxLength: 40, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Nombre para mostrar')),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Recibir notificaciones'), value: notificationsEnabled, onChanged: (value) => refresh(() => notificationsEnabled = value)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, (name: controller.text.trim(), notifications: notificationsEnabled)), child: const Text('Guardar')),
          ],
        )),
    );
    controller.dispose();
    if (!mounted || result == null || result.name.length < 2) return;
    try {
      await appState.updateProfile(result.name, preferences: {'notificationsEnabled': result.notifications});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Perfil actualizado.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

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

    final typedTickets = userTickets.cast<DigitalTicket>();
    final safeIdx = typedTickets.isEmpty
        ? 0
        : _activeTicketIndex.clamp(0, typedTickets.length - 1);
    final activePosterUrl = typedTickets.isNotEmpty
        ? AppConfig.tmdbImageUrl(typedTickets[safeIdx].poster)
        : '';

    return ClipRect(
      key: const ValueKey('mycinema-tickets-auth'),
      child: Stack(
        children: [
          // Fondo base de respaldo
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
          // Fondo dinámico con los colores reales del póster de la película activa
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
          // Viñeta suave para mantener contraste nítido en textos y puntos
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
                        Shadow(
                          color: Color(0x66000000),
                          blurRadius: 12,
                        ),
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
                          Shadow(
                            color: Color(0x66000000),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TicketCarousel(
                  tickets: typedTickets,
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
                      onPressed: () => _showWidgetPreviewSheet(
                        context,
                        typedTickets,
                      ),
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
        if (appState.authUser != null) ...[
          Card(
            child: ListTile(
              leading: CircleAvatar(child: Text(appState.authUser!.initial)),
              title: Text(appState.authUser!.displayName),
              subtitle: Text(appState.authUser!.email),
              trailing: IconButton(tooltip: 'Editar perfil', icon: const Icon(Icons.edit_outlined), onPressed: () => _editDisplayName(appState)),
            ),
          ),
          const SizedBox(height: 12),
        ],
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
        if (appState.authUser?.role == 'admin')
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

Future<void> _showWidgetPreviewSheet(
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
          // Marco simulando el fondo de pantalla del teléfono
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
    final qrVal = ticket != null
        ? '${ticket.code}-${ticket.seats.join(",")}'
        : 'CS7A9K-E5,E6';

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
                  child: CustomPaint(painter: DemoQrPainter(value: qrVal)),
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

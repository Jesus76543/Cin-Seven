import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../services/home_widget_service.dart';
import '../../state/app_state.dart';
import '../../state/ticket_office_state.dart';
import '../../widgets/cin_seven_logo.dart';
import '../../widgets/cinema_projector_navbar.dart';
import '../../widgets/intro_splash_overlay.dart';
import '../about/about_screen.dart';
import '../admin/admin_employees_view.dart';
import '../admin/admin_panel_screen.dart';
import '../auth/auth_sheet.dart';
import '../catalog/catalog_screen.dart';
import '../favorites/my_list_screen.dart';
import '../notifications/notifications_sheet.dart';
import '../search/search_screen.dart';
import '../staff/qr_scanner_screen.dart';
import '../tickets/ticket_office_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  int _concessionsJumpToken = 0;
  String? _focusConcessionProductId;
  late final AnimationController _tabFadeController;

  @override
  void initState() {
    super.initState();
    _tabFadeController = AnimationController(
      vsync: this,
      duration: CinemaMotion.fast,
      value: 1.0,
    );
    HomeWidgetService.setOpenTabHandler(_handleWidgetTab);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final initialTab = await HomeWidgetService.consumeInitialTab();
      if (mounted && initialTab != null) _handleWidgetTab(initialTab);
    });
  }

  void _handleWidgetTab(String tab) {
    if (!mounted) return;
    if (tab == 'taquilla') {
      _selectTab(1);
    } else if (tab == 'my_cinema') {
      _selectTab(3);
    }
  }

  @override
  void dispose() {
    HomeWidgetService.setOpenTabHandler(null);
    _tabFadeController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
    if (!CinemaMotion.reducedMotion(context)) {
      _tabFadeController.forward(from: 0.0);
    }
  }

  void _openDulceriaForCombo(String comboId) {
    setState(() {
      _focusConcessionProductId = comboId;
      _concessionsJumpToken += 1;
      _selectedIndex = 1;
    });
    if (!CinemaMotion.reducedMotion(context)) {
      _tabFadeController.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final ticketState = context.watch<TicketOfficeState>();
    final user = appState.authUser;
    final isDark = appState.isDark;
    if (user != null && (user.isAdmin || user.isEmployee)) {
      return Stack(
        children: [
          _StaffOrAdminShell(user: user, isAdmin: user.isAdmin),
          if (appState.introVisible)
            Positioned.fill(
              child: IntroSplashOverlay(
                onFinished: appState.dismissIntro,
              ),
            ),
        ],
      );
    }

    final ticketBadgeCount = ticketState.concessionCount;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            titleSpacing: 14,
            title: CinemaPressable(
              onTap: () => _selectTab(0),
              pressedScale: 0.96,
              child: const CinSevenLogo(width: 114, height: 32),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(
                height: 1,
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : const Color(0x1A14141E),
              ),
            ),
            actions: [
              CinemaPressable(
                onTap: () => Navigator.of(context).push(
                  CinemaPageRoute(
                    builder: (_) => SearchScreen(
                      initialMediaType: appState.catalogMode,
                    ),
                  ),
                ),
                child: Tooltip(
                  message: 'Buscar',
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : const Color(0x0D1A1C26),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.14)
                            : const Color(0x1F1A1C26),
                      ),
                    ),
                    child: const Icon(Icons.search, size: 19),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: () => showNotificationsSheet(context),
                icon: const Icon(Icons.notifications_none_rounded, size: 21),
                tooltip: 'Notificaciones',
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: CinemaPressable(
                  onTap: () => showAuthSheet(context),
                  child: Tooltip(
                    message: user != null ? 'Mi cuenta' : 'Cuenta y apariencia',
                    child: Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accent.withValues(alpha: 0.14),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Text(
                        user?.initial ?? 'C',
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: AnimatedBuilder(
            animation: _tabFadeController,
            builder: (context, child) {
              final v = CurvedAnimation(
                parent: _tabFadeController,
                curve: CinemaMotion.easeOut,
              ).value;
              return Opacity(
                opacity: 0.72 + v * 0.28,
                child: Transform.translate(
                  offset: Offset(0, (1 - v) * 6),
                  child: child,
                ),
              );
            },
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                const CatalogScreen(),
                TicketOfficeScreen(
                  concessionsJumpToken: _concessionsJumpToken,
                  focusConcessionProductId: _focusConcessionProductId,
                ),
                const MyListScreen(),
                AboutScreen(
                  onExploreCatalog: () => _selectTab(0),
                  onOpenConcessionsForCombo: _openDulceriaForCombo,
                ),
              ],
            ),
          ),
          bottomNavigationBar: CinemaProjectorNavbar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: _selectTab,
            items: [
              const ProjectorNavItem(
                icon: Icons.explore_outlined,
                selectedIcon: Icons.explore,
                label: 'Explorar',
              ),
              ProjectorNavItem(
                icon: Icons.confirmation_number_outlined,
                selectedIcon: Icons.confirmation_number,
                label: 'Taquilla',
                badgeCount: ticketBadgeCount,
              ),
              ProjectorNavItem(
                icon: Icons.favorite_border,
                selectedIcon: Icons.favorite,
                label: 'Mi lista',
                badgeCount: appState.favoriteMovies.length,
              ),
              ProjectorNavItem(
                icon: Icons.stars_outlined,
                selectedIcon: Icons.stars,
                label: 'Mi Cine',
                badgeCount: ticketState.ticketsForUser(user?.email).length,
              ),
            ],
          ),
        ),
        if (appState.introVisible)
          Positioned.fill(
            child: IntroSplashOverlay(
              onFinished: appState.dismissIntro,
            ),
          ),
      ],
    );
  }
}

class _StaffOrAdminShell extends StatefulWidget {
  final dynamic user;
  final bool isAdmin;

  const _StaffOrAdminShell({
    required this.user,
    required this.isAdmin,
  });

  @override
  State<_StaffOrAdminShell> createState() => _StaffOrAdminShellState();
}

class _StaffOrAdminShellState extends State<_StaffOrAdminShell> {
  int _tabIndex = 0;

  @override
  void didUpdateWidget(covariant _StaffOrAdminShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final maxTab = widget.isAdmin ? 2 : 1;
    if (_tabIndex > maxTab) {
      _tabIndex = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = appState.isDark;
    final pages = widget.isAdmin
        ? const [
            AdminPanelScreen(embedded: true),
            AdminEmployeesView(),
            QrScannerScreen(),
          ]
        : const [
            QrScannerScreen(),
            QrScannerScreen(showHistoryOnly: true),
          ];

    final navItems = widget.isAdmin
        ? const [
            ProjectorNavItem(
              icon: Icons.dashboard_outlined,
              selectedIcon: Icons.dashboard_rounded,
              label: 'Panel',
            ),
            ProjectorNavItem(
              icon: Icons.badge_outlined,
              selectedIcon: Icons.badge_rounded,
              label: 'Empleados',
            ),
            ProjectorNavItem(
              icon: Icons.qr_code_scanner_outlined,
              selectedIcon: Icons.qr_code_scanner_rounded,
              label: 'Escáner QR',
            ),
          ]
        : const [
            ProjectorNavItem(
              icon: Icons.qr_code_scanner_outlined,
              selectedIcon: Icons.qr_code_scanner_rounded,
              label: 'Escáner QR',
            ),
            ProjectorNavItem(
              icon: Icons.fact_check_outlined,
              selectedIcon: Icons.fact_check_rounded,
              label: 'Registros',
            ),
          ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CinSevenLogo(width: 102, height: 28),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.55),
                ),
              ),
              child: Text(
                widget.isAdmin ? 'ADMIN' : 'EMPLEADO',
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : const Color(0x1A14141E),
          ),
        ),
        actions: [
          IconButton(
            onPressed: appState.toggleTheme,
            icon: Icon(
              isDark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
              size: 20,
            ),
            tooltip: isDark ? 'Modo claro' : 'Modo oscuro',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: CinemaPressable(
              onTap: () => showAuthSheet(context),
              child: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withValues(alpha: 0.14),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.65),
                  ),
                ),
                child: Text(
                  widget.user.initial,
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex.clamp(0, pages.length - 1),
        children: pages,
      ),
      bottomNavigationBar: CinemaProjectorNavbar(
        selectedIndex: _tabIndex.clamp(0, navItems.length - 1),
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        items: navItems,
      ),
    );
  }
}

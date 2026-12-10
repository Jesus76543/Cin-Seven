import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'core/network/api_client.dart';
import 'core/storage/local_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/shell/home_shell.dart';
import 'services/auth_service.dart';
import 'services/movies_service.dart';
import 'services/tickets_service.dart';
import 'state/app_state.dart';
import 'state/ticket_office_state.dart';

class CinSevenApp extends StatefulWidget {
  final bool skipNetworkInit;
  final bool showIntroOnStart;
  final LocalStorage? storageOverride;
  final ApiClient? apiClientOverride;

  const CinSevenApp({
    super.key,
    this.skipNetworkInit = false,
    this.showIntroOnStart = true,
    this.storageOverride,
    this.apiClientOverride,
  });

  @override
  State<CinSevenApp> createState() => _CinSevenAppState();
}

class _CinSevenAppState extends State<CinSevenApp> {
  late final AppState _appState;
  late final TicketOfficeState _ticketOfficeState;
  String? _lastSyncedEmail;

  void _onAuthChanged() {
    if (widget.skipNetworkInit) return;
    final email = _appState.authUser?.email;
    if (email == null || email.isEmpty) {
      _lastSyncedEmail = null;
      _ticketOfficeState.setActiveAccount(null);
      return;
    }
    if (email != _lastSyncedEmail) {
      _lastSyncedEmail = email;
      _ticketOfficeState.setActiveAccount(email);
    }
  }

  @override
  void initState() {
    super.initState();
    final storage = widget.storageOverride ?? LocalStorage();
    final apiClient = widget.apiClientOverride ?? ApiClient(storage: storage);
    final moviesService = MoviesService(apiClient);
    final authService = AuthService(apiClient, storage);
    final ticketsService = TicketsService(apiClient);

    _appState = AppState(
      storage: storage,
      apiClient: apiClient,
      moviesService: moviesService,
      authService: authService,
    );
    _ticketOfficeState = TicketOfficeState(
      storage: storage,
      moviesService: moviesService,
      ticketsService: ticketsService,
    );

    if (!widget.showIntroOnStart) {
      _appState.dismissIntro();
    }

    _appState.addListener(_onAuthChanged);
    _appState.initialize(skipNetwork: widget.skipNetworkInit);
    if (!widget.skipNetworkInit) {
      _ticketOfficeState.loadBillboard();
    }
  }

  @override
  void dispose() {
    _appState.removeListener(_onAuthChanged);
    _appState.dispose();
    _ticketOfficeState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: _appState),
        ChangeNotifierProvider<TicketOfficeState>.value(
          value: _ticketOfficeState,
        ),
      ],
      child: Consumer<AppState>(
        builder: (context, appState, _) {
          return MaterialApp(
            title: 'CIN SEVEN',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: appState.themeMode,
            home: const HomeShell(),
          );
        },
      ),
    );
  }
}

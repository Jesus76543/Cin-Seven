import 'package:material_ui/material_ui.dart';
import '../core/network/api_client.dart';
import '../core/storage/local_storage.dart';
import '../models/media_item.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/movies_service.dart';

class CatalogCategory {
  final String title;
  final String path;

  const CatalogCategory({required this.title, required this.path});
}

const List<CatalogCategory> movieCategories = [
  CatalogCategory(title: 'En tendencia', path: '/trending/movie/week'),
  CatalogCategory(title: 'Populares', path: '/movie/popular'),
  CatalogCategory(title: 'Mejor calificadas', path: '/movie/top_rated'),
  CatalogCategory(title: 'Próximamente', path: '/movie/upcoming'),
];

const List<CatalogCategory> tvCategories = [
  CatalogCategory(title: 'En tendencia', path: '/trending/tv/week'),
  CatalogCategory(title: 'Populares', path: '/tv/popular'),
  CatalogCategory(title: 'Mejor calificadas', path: '/tv/top_rated'),
  CatalogCategory(title: 'En emisión', path: '/tv/on_the_air'),
];

class AppState extends ChangeNotifier {
  final LocalStorage storage;
  final ApiClient apiClient;
  final MoviesService moviesService;
  final AuthService authService;

  AppState({
    required this.storage,
    required this.apiClient,
    required this.moviesService,
    required this.authService,
  });

  ThemeMode _themeMode = ThemeMode.dark;
  bool _introVisible = true;
  bool _initialized = false;
  bool _backendHealthy = true;

  AuthUser? _authUser;
  List<MediaItem> _favoriteMovies = [];
  String _favoriteError = '';

  String _catalogMode = 'movie';
  MediaItem? _heroMovie;
  MediaItem? _heroSeries;
  List<MediaItem> _trendingSidebar = [];
  String _catalogError = '';
  bool _catalogLoading = true;

  final Map<String, List<MediaItem>> _categoryMovies = {};
  final Map<String, String> _categoryErrors = {};

  List<Genre> _movieGenres = [];
  Genre? _selectedGenre;
  CatalogCategory? _selectedTvCategory;
  List<MediaItem> _genreMovies = [];
  bool _genreLoading = false;
  String _genreError = '';

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;
  bool get introVisible => _introVisible;
  bool get initialized => _initialized;
  bool get backendHealthy => _backendHealthy;
  String get apiBaseUrl => apiClient.baseUrl;

  AuthUser? get authUser => _authUser;
  List<MediaItem> get favoriteMovies => _favoriteMovies;
  Set<int> get favoriteIds => _favoriteMovies.map((m) => m.id).toSet();
  String get favoriteError => _favoriteError;

  String get catalogMode => _catalogMode;
  MediaItem? get currentHero => _catalogMode == 'tv' ? _heroSeries : _heroMovie;
  List<MediaItem> get trendingSidebar => _trendingSidebar;
  String get catalogError => _catalogError;
  bool get catalogLoading => _catalogLoading;

  List<Genre> get movieGenres => _movieGenres;
  Genre? get selectedGenre => _selectedGenre;
  CatalogCategory? get selectedTvCategory => _selectedTvCategory;
  List<MediaItem> get genreMovies => _genreMovies;
  bool get genreLoading => _genreLoading;
  String get genreError => _genreError;

  List<MediaItem> itemsForCategory(String path) =>
      _categoryMovies[path] ?? const [];

  String errorForCategory(String path) => _categoryErrors[path] ?? '';

  Future<void> initialize({bool skipNetwork = false}) async {
    if (_initialized) return;
    _initialized = true;

    final isLight = await storage.isLightTheme();
    _themeMode = isLight ? ThemeMode.light : ThemeMode.dark;

    final savedApiUrl = await storage.getApiUrl();
    if (savedApiUrl != null && savedApiUrl.isNotEmpty) {
      apiClient.setBaseUrl(savedApiUrl);
    }
    notifyListeners();

    if (skipNetwork) {
      _catalogLoading = false;
      notifyListeners();
      return;
    }

    await Future.wait([
      _hydrateSession(),
      loadCatalog(),
      refreshHealth(),
    ]);
  }

  Future<void> refreshHealth() async {
    _backendHealthy = await apiClient.checkHealth();
    notifyListeners();
  }

  Future<void> setApiBaseUrl(String newUrl) async {
    await storage.setApiUrl(newUrl);
    apiClient.setBaseUrl(newUrl);
    notifyListeners();
    await refreshHealth();
    await loadCatalog();
  }

  void dismissIntro() {
    if (!_introVisible) return;
    _introVisible = false;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await storage.setThemeLight(_themeMode == ThemeMode.light);
    notifyListeners();
    final user = _authUser;
    if (user != null) {
      try {
        _authUser = await authService.updateProfile(
          user.displayName,
          preferences: {'theme': isDark ? 'dark' : 'light'},
        );
        notifyListeners();
      } catch (_) {
        // El modo elegido sigue guardado localmente aunque la API esté desconectada.
      }
    }
  }

  Future<void> _applyUserPreferences() async {
    final theme = _authUser?.profile?.preferences?['theme'];
    if (theme == 'dark' || theme == 'light') {
      _themeMode = theme == 'light' ? ThemeMode.light : ThemeMode.dark;
      await storage.setThemeLight(theme == 'light');
    }
  }

  Future<void> _hydrateSession() async {
    final token = await storage.getSessionToken();
    if (token == null || token.isEmpty) return;
    try {
      _authUser = await authService.getMe();
      await _applyUserPreferences();
      await loadFavorites();
    } catch (_) {
      await authService.signOut();
      _authUser = null;
      _favoriteMovies = [];
    }
    notifyListeners();
  }

  Future<void> loadCatalog() async {
    _catalogLoading = true;
    _catalogError = '';
    notifyListeners();

    try {
      await Future.wait([
        _loadCategory(movieCategories[0].path, 'movie'),
        _loadCategory(movieCategories[1].path, 'movie'),
        _loadCategory(movieCategories[2].path, 'movie'),
        _loadCategory(movieCategories[3].path, 'movie'),
        _loadCategory(tvCategories[0].path, 'tv'),
        _loadCategory(tvCategories[1].path, 'tv'),
        _loadCategory(tvCategories[2].path, 'tv'),
        _loadCategory(tvCategories[3].path, 'tv'),
        moviesService
            .getMovieGenres()
            .then((genres) {
              if (genres.isNotEmpty) _movieGenres = genres;
            })
            .catchError((_) {}),
      ]);
      final trendingMovies = _categoryMovies['/trending/movie/week'] ?? const [];
      if (trendingMovies.isNotEmpty) {
        _heroMovie = trendingMovies.first;
        _trendingSidebar = trendingMovies.skip(1).take(4).toList();
      }
      final trendingTv = _categoryMovies['/trending/tv/week'] ?? const [];
      if (trendingTv.isNotEmpty) {
        _heroSeries = trendingTv.first;
      }
    } catch (err) {
      _catalogError = err.toString();
    } finally {
      _catalogLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadCategory(String path, String mediaType) async {
    try {
      final results = await moviesService.getList(path, mediaType: mediaType);
      _categoryMovies[path] = results;
      _categoryErrors.remove(path);
    } catch (err) {
      _categoryErrors[path] = err.toString();
      if (path == '/trending/movie/week') {
        _catalogError = err.toString();
      }
    }
  }

  void setCatalogMode(String mode) {
    if (_catalogMode == mode) return;
    _catalogMode = mode;
    _selectedGenre = null;
    _selectedTvCategory = null;
    _genreMovies = [];
    _genreError = '';
    notifyListeners();
  }

  void selectTvCategory(CatalogCategory? category) {
    if (_selectedTvCategory?.path == category?.path) return;
    _selectedTvCategory = category;
    notifyListeners();
  }

  Future<void> selectGenre(Genre? genre) async {
    _selectedGenre = genre;
    if (genre == null) {
      _genreMovies = [];
      _genreError = '';
      _genreLoading = false;
      notifyListeners();
      return;
    }
    _genreLoading = true;
    _genreError = '';
    notifyListeners();
    try {
      _genreMovies = await moviesService.discoverMoviesByGenre(genre.id);
    } catch (err) {
      _genreError = err.toString();
    } finally {
      _genreLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadFavorites() async {
    if (_authUser == null) {
      _favoriteMovies = [];
      return;
    }
    try {
      _favoriteMovies = await authService.getFavorites();
      _favoriteError = '';
    } catch (err) {
      _favoriteError = err.toString();
    }
    notifyListeners();
  }

  Future<bool> toggleFavorite(
    MediaItem movie, {
    required VoidCallback onRequireLogin,
  }) async {
    if (_authUser == null) {
      onRequireLogin();
      return false;
    }
    _favoriteError = '';
    final already = favoriteIds.contains(movie.id);
    try {
      if (already) {
        await authService.removeFavorite(movie.id);
        _favoriteMovies =
            _favoriteMovies.where((item) => item.id != movie.id).toList();
      } else {
        await authService.addFavorite(movie);
        _favoriteMovies = [movie, ..._favoriteMovies];
      }
      notifyListeners();
      return true;
    } catch (err) {
      _favoriteError = err.toString();
      if (_favoriteError.toLowerCase().contains('sesión')) {
        await signOut();
        onRequireLogin();
      } else {
        notifyListeners();
      }
      return false;
    }
  }

  Future<void> login(String email, String password) async {
    _authUser = await authService.login(email: email, password: password);
    await _applyUserPreferences();
    await loadFavorites();
    notifyListeners();
  }

  Future<void> register(
    String email,
    String password,
    String displayName,
  ) async {
    _authUser = await authService.register(
      email: email,
      password: password,
      displayName: displayName,
    );
    await _applyUserPreferences();
    await loadFavorites();
    notifyListeners();
  }

  Future<void> loginWithGoogle(String idToken) async {
    _authUser = await authService.loginWithGoogle(idToken);
    await _applyUserPreferences();
    await loadFavorites();
    notifyListeners();
  }

  Future<void> signOut() async {
    await authService.signOut();
    _authUser = null;
    _favoriteMovies = [];
    _favoriteError = '';
    notifyListeners();
  }

  Future<void> updateProfile(String displayName, {Map<String, dynamic>? preferences}) async {
    _authUser = await authService.updateProfile(displayName, preferences: preferences);
    notifyListeners();
  }
}

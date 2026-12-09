import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/media_item.dart';

/// Sistema de diseño y paleta de CIN SEVEN con paridad para tema oscuro y claro.
class AppColors {
  static const Color accent = Color(0xFFF2384F);
  static const Color lightAccent = Color(0xFFC5263E);

  // Superficies oscuras
  static const Color darkBg = Color(0xFF08090D);
  static const Color darkSurface = Color(0xFF111016);
  static const Color darkElevated = Color(0xFF18171F);
  static const Color darkBorder = Color(0x1FFFFFFF);
  static const Color darkText = Color(0xFFF5F4F1);
  static const Color darkMuted = Color(0xFFA09FA5);

  // Superficies claras
  static const Color lightBg = Color(0xFFF3F2F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightElevated = Color(0xFFFAF9FC);
  static const Color lightBorder = Color(0x211A1C26);
  static const Color lightText = Color(0xFF191A20);
  static const Color lightMuted = Color(0xFF696B75);

  // Paleta de taquilla y boletos
  static const Color ticketPaper = Color(0xFFF8F5FA);
  static const Color ticketPaperAlt = Color(0xFFF1E8FB);
  static const Color ticketInk = Color(0xFF17121D);
  static const Color ticketMuted = Color(0xFF766A80);
  static const Color cinemaStageBg = Color(0xFF08090E);
}

const Map<int, Color> genreAccents = {
  28: Color(0xFFF04B62),
  12: Color(0xFFF0A44B),
  16: Color(0xFFAE74FF),
  35: Color(0xFFF5C451),
  80: Color(0xFFD45D55),
  99: Color(0xFF58C9BB),
  18: Color(0xFF57A9E8),
  10751: Color(0xFF56D5C4),
  14: Color(0xFFA67BFF),
  36: Color(0xFFC8A36E),
  27: Color(0xFFE34E68),
  10402: Color(0xFFEE71BB),
  9648: Color(0xFF8B83FF),
  10749: Color(0xFFEE799E),
  878: Color(0xFF54C8EF),
  10770: Color(0xFF87BA75),
  53: Color(0xFFB4D45A),
  10752: Color(0xFF9AAEC3),
  37: Color(0xFFDC9B58),
};

/// Calcula el color de acento cinematográfico según el género o título del filme.
Color getFilmAccent({List<Genre> genres = const [], String title = ''}) {
  for (final genre in genres) {
    final mapped = genreAccents[genre.id];
    if (mapped != null) return mapped;
  }
  final source = title.isEmpty ? 'cin-seven' : title;
  var hash = 0;
  for (final rune in source.runes) {
    hash += rune;
  }
  return HSLColor.fromAHSL(1, (hash % 360).toDouble(), 0.76, 0.64).toColor();
}

class AppTheme {
  static TextTheme _buildTextTheme(TextTheme base, Color primary, Color muted) {
    final bodyFont = GoogleFonts.dmSans().fontFamily;
    final displayFont = GoogleFonts.spaceGrotesk().fontFamily;

    TextStyle? withFont(TextStyle? style, String? family, Color color,
        {FontWeight? weight, double? letterSpacing}) {
      return (style ?? const TextStyle()).copyWith(
        fontFamily: family,
        color: color,
        fontWeight: weight,
        letterSpacing: letterSpacing,
      );
    }

    return base
        .apply(fontFamily: bodyFont, bodyColor: primary, displayColor: primary)
        .copyWith(
          displayLarge: withFont(base.displayLarge, displayFont, primary,
              weight: FontWeight.w700, letterSpacing: -1.8),
          displayMedium: withFont(base.displayMedium, displayFont, primary,
              weight: FontWeight.w700, letterSpacing: -1.3),
          displaySmall: withFont(base.displaySmall, displayFont, primary,
              weight: FontWeight.w600, letterSpacing: -0.9),
          headlineLarge: withFont(base.headlineLarge, displayFont, primary,
              weight: FontWeight.w600, letterSpacing: -0.8),
          headlineMedium: withFont(base.headlineMedium, displayFont, primary,
              weight: FontWeight.w600, letterSpacing: -0.6),
          headlineSmall: withFont(base.headlineSmall, displayFont, primary,
              weight: FontWeight.w600, letterSpacing: -0.4),
          titleLarge: withFont(base.titleLarge, displayFont, primary,
              weight: FontWeight.w600, letterSpacing: -0.3),
          titleMedium: withFont(base.titleMedium, bodyFont, primary,
              weight: FontWeight.w600),
          bodyMedium: withFont(base.bodyMedium, bodyFont, primary),
          bodySmall: withFont(base.bodySmall, bodyFont, muted),
          labelSmall: withFont(base.labelSmall, bodyFont, muted,
              weight: FontWeight.w700, letterSpacing: 1.4),
        );
  }

  static ThemeData dark() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.darkBg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        onPrimary: Colors.white,
        secondary: Color(0xFFFF6574),
        onSecondary: Colors.white,
        surface: AppColors.darkSurface,
        onSurface: AppColors.darkText,
        surfaceContainerHighest: AppColors.darkElevated,
        outline: AppColors.darkBorder,
        error: Color(0xFFFF8882),
      ),
      textTheme: _buildTextTheme(
        base.textTheme,
        AppColors.darkText,
        AppColors.darkMuted,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBg,
        foregroundColor: AppColors.darkText,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xF00B0C11),
        indicatorColor: AppColors.accent.withValues(alpha: 0.18),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.accent, size: 22);
          }
          return const IconThemeData(color: AppColors.darkMuted, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? AppColors.darkText
                : AppColors.darkMuted,
          );
        }),
      ),
      dividerColor: AppColors.darkBorder,
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.darkElevated,
        contentTextStyle: TextStyle(color: AppColors.darkText),
      ),
    );
  }

  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.lightBg,
      colorScheme: const ColorScheme.light(
        primary: AppColors.lightAccent,
        onPrimary: Colors.white,
        secondary: AppColors.accent,
        onSecondary: Colors.white,
        surface: AppColors.lightSurface,
        onSurface: AppColors.lightText,
        surfaceContainerHighest: AppColors.lightElevated,
        outline: AppColors.lightBorder,
        error: Color(0xFFB3261E),
      ),
      textTheme: _buildTextTheme(
        base.textTheme,
        AppColors.lightText,
        AppColors.lightMuted,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xF5F9F8FB),
        foregroundColor: AppColors.lightText,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xF5FFFFFF),
        indicatorColor: AppColors.lightAccent.withValues(alpha: 0.12),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.lightAccent, size: 22);
          }
          return const IconThemeData(color: AppColors.lightMuted, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? AppColors.lightText
                : AppColors.lightMuted,
          );
        }),
      ),
      dividerColor: AppColors.lightBorder,
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.lightText,
        contentTextStyle: TextStyle(color: Colors.white),
      ),
    );
  }
}

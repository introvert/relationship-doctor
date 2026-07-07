import 'package:flutter/material.dart';

/// The Mend design system.
///
/// NOTE: The intended visual language references an internal "Mend" design file
/// that could not be imported in this environment. This is an original, faithful
/// interpretation of the brief: a calm, private, confident advisor — warm
/// off-white surfaces, deep ink text, and a muted teal primary.
class MendColors {
  const MendColors._();

  // Brand
  static const Color primary = Color(0xFF2E7D6B); // muted teal-green
  static const Color primaryDark = Color(0xFF3E9E88);
  static const Color ink = Color(0xFF1F2421); // deep charcoal
  static const Color inkSoft = Color(0xFF54605A);

  // Light surfaces
  static const Color bgLight = Color(0xFFFAF8F5); // warm off-white
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceMutedLight = Color(0xFFF1EEE8);

  // Dark surfaces
  static const Color bgDark = Color(0xFF15181A);
  static const Color surfaceDark = Color(0xFF1E2225);
  static const Color surfaceMutedDark = Color(0xFF262B2E);
  static const Color inkDark = Color(0xFFECEFEC);
  static const Color inkSoftDark = Color(0xFFA6B0AB);

  // Semantic
  static const Color alert = Color(0xFFB8791F); // soft amber, not alarming
  static const Color alertBg = Color(0xFFFBF0DC);
  static const Color alertBgDark = Color(0xFF3A2E14);
  static const Color warn = Color(0xFF8A6D3B);
  static const Color danger = Color(0xFFB3403A);
  static const Color success = Color(0xFF2E7D6B);
}

class MendRadius {
  const MendRadius._();
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 20;
  static const double pill = 999;
}

class MendSpace {
  const MendSpace._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: isDark ? MendColors.primaryDark : MendColors.primary,
      onPrimary: Colors.white,
      secondary: isDark ? MendColors.primaryDark : MendColors.primary,
      onSecondary: Colors.white,
      error: MendColors.danger,
      onError: Colors.white,
      surface: isDark ? MendColors.surfaceDark : MendColors.surfaceLight,
      onSurface: isDark ? MendColors.inkDark : MendColors.ink,
    );

    final bg = isDark ? MendColors.bgDark : MendColors.bgLight;
    final ink = isDark ? MendColors.inkDark : MendColors.ink;
    final inkSoft = isDark ? MendColors.inkSoftDark : MendColors.inkSoft;

    final baseText = Typography.material2021(platform: TargetPlatform.android)
        .black
        .apply(displayColor: ink, bodyColor: ink);

    final textTheme = baseText.copyWith(
      displaySmall: baseText.displaySmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: ink,
        height: 1.15,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      bodyLarge: baseText.bodyLarge?.copyWith(color: ink, height: 1.4),
      bodyMedium: baseText.bodyMedium?.copyWith(color: inkSoft, height: 1.4),
      labelLarge: baseText.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      textTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        foregroundColor: ink,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardTheme(
        color: isDark ? MendColors.surfaceDark : MendColors.surfaceLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MendRadius.md),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor:
            isDark ? MendColors.surfaceMutedDark : MendColors.surfaceMutedLight,
        selectedColor: scheme.primary.withOpacity(isDark ? 0.28 : 0.14),
        labelStyle: textTheme.labelLarge?.copyWith(color: ink),
        secondaryLabelStyle: textTheme.labelLarge,
        side: BorderSide(color: _hairline(isDark)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MendRadius.pill),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? MendColors.surfaceDark : MendColors.surfaceLight,
        hintStyle: textTheme.bodyMedium,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MendRadius.md),
          borderSide: BorderSide(color: _hairline(isDark)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MendRadius.md),
          borderSide: BorderSide(color: _hairline(isDark)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MendRadius.md),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MendRadius.md),
          ),
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: _hairline(isDark)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MendRadius.md),
          ),
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: scheme.primary),
      ),
      dividerTheme: DividerThemeData(color: _hairline(isDark), thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        contentTextStyle: TextStyle(color: isDark ? MendColors.ink : Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MendRadius.sm),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor:
            isDark ? MendColors.surfaceDark : MendColors.surfaceLight,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withOpacity(isDark ? 0.28 : 0.14),
        elevation: 0,
        labelTextStyle: MaterialStatePropertyAll(
          textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  static Color _hairline(bool isDark) =>
      isDark ? const Color(0xFF323A3D) : const Color(0xFFE7E2D9);
}

/// Convenience extensions for surface/soft colors that are not part of the
/// stock [ColorScheme] but are used throughout the UI.
extension MendThemeX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get mutedSurface =>
      isDark ? MendColors.surfaceMutedDark : MendColors.surfaceMutedLight;
  Color get inkSoft => isDark ? MendColors.inkSoftDark : MendColors.inkSoft;
  Color get hairline =>
      isDark ? const Color(0xFF323A3D) : const Color(0xFFE7E2D9);
  Color get alertBg =>
      isDark ? MendColors.alertBgDark : MendColors.alertBg;
}

/// A soft drop shadow used on cards throughout the app.
List<BoxShadow> mendCardShadow(bool isDark) => [
      BoxShadow(
        color: isDark
            ? Colors.black.withOpacity(0.30)
            : const Color(0xFF2E7D6B).withOpacity(0.06),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ];

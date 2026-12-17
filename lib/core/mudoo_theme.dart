import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// ============================================
/// MUDOO DESIGN SYSTEM - Thème Semi-Futuriste
/// ============================================
/// Palette: Noir profond, gris, néons subtiles
/// Style: Moderne, élégant, lisible

class MudooTheme {
  MudooTheme._();

  // ==========================================
  // PALETTE DE COULEURS - Néons & Sombres
  // ==========================================

  /// Noir profond - Fond principal
  static const Color backgroundDark = Color(0xFF0A0A0F);
  static const Color backgroundDarker = Color(0xFF050508);
  static const Color backgroundCard = Color(0xFF141419);
  static const Color backgroundElevated = Color(0xFF1E1E26);

  /// Gris élégants
  static const Color grey900 = Color(0xFF1A1A23);
  static const Color grey800 = Color(0xFF252532);
  static const Color grey700 = Color(0xFF323240);
  static const Color grey600 = Color(0xFF4A4A5A);
  static const Color grey500 = Color(0xFF6B6B7B);
  static const Color grey400 = Color(0xFF8A8A9A);
  static const Color grey300 = Color(0xFFB4B4C0);
  static const Color grey200 = Color(0xFFD0D0DA);
  static const Color grey100 = Color(0xFFE8E8EE);

  /// Couleurs Néon - Accents électriques
  static const Color neonBlue = Color(0xFF00D4FF);
  static const Color neonBlueGlow = Color(0x6600D4FF);
  static const Color neonPurple = Color(0xFF9D4EDD);
  static const Color neonPurpleGlow = Color(0x669D4EDD);
  static const Color neonTurquoise = Color(0xFF00F5D4);
  static const Color neonTurquoiseGlow = Color(0x6600F5D4);
  static const Color neonPink = Color(0xFFFF006E);
  static const Color neonPinkGlow = Color(0x66FF006E);

  /// Couleurs sémantiques
  static const Color success = Color(0xFF00C897);
  static const Color warning = Color(0xFFFFB703);
  static const Color error = Color(0xFFFF4757);
  static const Color info = Color(0xFF00D4FF);

  /// Texte
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB4B4C0);
  static const Color textTertiary = Color(0xFF8A8A9A);
  static const Color textDisabled = Color(0xFF4A4A5A);

  /// Dégradés
  static const LinearGradient gradientNeon = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [neonBlue, neonPurple],
  );

  static const LinearGradient gradientDark = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [backgroundElevated, backgroundDark],
  );

  static const LinearGradient gradientCard = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [grey800, grey900],
  );

  // ==========================================
  // TYPOGRAPHIE - Élégante & Lisible
  // ==========================================

  static const String fontDisplay = 'Inter';
  static const String fontBody = 'Inter';

  /// Styles de texte
  static TextStyle get displayLarge => const TextStyle(
    fontFamily: fontDisplay,
    fontSize: 48,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.5,
    color: textPrimary,
    height: 1.1,
  );

  static TextStyle get displayMedium => const TextStyle(
    fontFamily: fontDisplay,
    fontSize: 36,
    fontWeight: FontWeight.w700,
    letterSpacing: -1,
    color: textPrimary,
    height: 1.2,
  );

  static TextStyle get displaySmall => const TextStyle(
    fontFamily: fontDisplay,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    color: textPrimary,
    height: 1.3,
  );

  static TextStyle get headlineLarge => const TextStyle(
    fontFamily: fontDisplay,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    color: textPrimary,
    height: 1.3,
  );

  static TextStyle get headlineMedium => const TextStyle(
    fontFamily: fontDisplay,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.25,
    color: textPrimary,
    height: 1.4,
  );

  static TextStyle get headlineSmall => const TextStyle(
    fontFamily: fontDisplay,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    color: textPrimary,
    height: 1.4,
  );

  static TextStyle get titleLarge => const TextStyle(
    fontFamily: fontBody,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.15,
    color: textPrimary,
    height: 1.5,
  );

  static TextStyle get titleMedium => const TextStyle(
    fontFamily: fontBody,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    color: textPrimary,
    height: 1.5,
  );

  static TextStyle get titleSmall => const TextStyle(
    fontFamily: fontBody,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    color: textSecondary,
    height: 1.5,
  );

  static TextStyle get bodyLarge => const TextStyle(
    fontFamily: fontBody,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.5,
    color: textSecondary,
    height: 1.6,
  );

  static TextStyle get bodyMedium => const TextStyle(
    fontFamily: fontBody,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.25,
    color: textSecondary,
    height: 1.6,
  );

  static TextStyle get bodySmall => const TextStyle(
    fontFamily: fontBody,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.4,
    color: textTertiary,
    height: 1.5,
  );

  static TextStyle get labelLarge => const TextStyle(
    fontFamily: fontBody,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
    color: textPrimary,
    height: 1.5,
  );

  static TextStyle get labelMedium => const TextStyle(
    fontFamily: fontBody,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
    color: textSecondary,
    height: 1.5,
  );

  static TextStyle get labelSmall => const TextStyle(
    fontFamily: fontBody,
    fontSize: 10,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
    color: textTertiary,
    height: 1.5,
  );

  // ==========================================
  // DIMENSIONS & RAYONS
  // ==========================================

  static const double radiusXs = 4;
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusFull = 9999;

  static const double spacingXs = 4;
  static const double spacingSm = 8;
  static const double spacingMd = 16;
  static const double spacingLg = 24;
  static const double spacingXl = 32;
  static const double spacing2xl = 48;
  static const double spacing3xl = 64;

  // ==========================================
  // OMBRES & EFFETS
  // ==========================================

  static BoxShadow get shadowSm => BoxShadow(
    color: Colors.black.withValues(alpha: 0.2),
    blurRadius: 4,
    offset: const Offset(0, 2),
  );

  static BoxShadow get shadowMd => BoxShadow(
    color: Colors.black.withValues(alpha: 0.3),
    blurRadius: 8,
    offset: const Offset(0, 4),
  );

  static BoxShadow get shadowLg => BoxShadow(
    color: Colors.black.withValues(alpha: 0.4),
    blurRadius: 16,
    offset: const Offset(0, 8),
  );

  static BoxShadow get shadowNeonBlue =>
      const BoxShadow(color: neonBlueGlow, blurRadius: 20, spreadRadius: 2);

  static BoxShadow get shadowNeonPurple =>
      const BoxShadow(color: neonPurpleGlow, blurRadius: 20, spreadRadius: 2);

  static BoxShadow get shadowNeonTurquoise => const BoxShadow(
    color: neonTurquoiseGlow,
    blurRadius: 20,
    spreadRadius: 2,
  );

  // ==========================================
  // THÈMES FLUTTER
  // ==========================================

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: backgroundDark,
      colorScheme: const ColorScheme.dark(
        primary: neonBlue,
        onPrimary: backgroundDark,
        secondary: neonPurple,
        onSecondary: backgroundDark,
        tertiary: neonTurquoise,
        surface: backgroundCard,
        onSurface: textPrimary,
        surfaceContainerHighest: grey800,
        onSurfaceVariant: textSecondary,
        outline: grey600,
        error: error,
        onError: textPrimary,
      ),
      textTheme: TextTheme(
        displayLarge: displayLarge,
        displayMedium: displayMedium,
        displaySmall: displaySmall,
        headlineLarge: headlineLarge,
        headlineMedium: headlineMedium,
        headlineSmall: headlineSmall,
        titleLarge: titleLarge,
        titleMedium: titleMedium,
        titleSmall: titleSmall,
        bodyLarge: bodyLarge,
        bodyMedium: bodyMedium,
        bodySmall: bodySmall,
        labelLarge: labelLarge,
        labelMedium: labelMedium,
        labelSmall: labelSmall,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: backgroundDark.withValues(alpha: 0.8),
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: headlineMedium,
      ),
      cardTheme: CardThemeData(
        color: backgroundCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: backgroundElevated,
        selectedItemColor: neonBlue,
        unselectedItemColor: grey500,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: neonBlue,
        foregroundColor: backgroundDark,
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: neonBlue,
        inactiveTrackColor: grey700,
        thumbColor: neonBlue,
        overlayColor: neonBlueGlow,
        trackHeight: 4,
      ),
      dividerTheme: const DividerThemeData(color: grey700, thickness: 1),
    );
  }

  // ==========================================
  // THÈME CLAIR (Optionnel)
  // ==========================================

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF8F9FA),
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF0066CC),
        onPrimary: Colors.white,
        secondary: Color(0xFF7B2CBF),
        surface: Colors.white,
        surfaceContainerHighest: Color(0xFFE9ECEF),
        onSurface: Color(0xFF212529),
        onSurfaceVariant: Color(0xFF495057),
        outline: Color(0xFFADB5BD),
      ),
    );
  }
}

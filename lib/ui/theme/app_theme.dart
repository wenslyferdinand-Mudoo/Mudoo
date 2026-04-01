import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// MUDOO DESIGN SYSTEM v2.0
/// Thème semi-futuriste, moderne et élégant
/// Material 3 compliant

class MudooTheme {
  MudooTheme._();

  // ==========================================
  // PALETTE COULEURS - Design Semi-Futuriste
  // ==========================================

  /// Backgrounds (fonds sombres profonds)
  static const Color background = Color(0xFF0B0B0F);
  static const Color backgroundDark = Color(0xFF08080A);
  static const Color surface = Color(0xFF15151C);
  static const Color surfaceElevated = Color(0xFF1E1E28);
  static const Color surfaceVariant = Color(0xFF252530);

  /// Accents néon futuristes
  static const Color accent = Color(0xFF6C5CE7); // Violet principal
  static const Color accentLight = Color(0xFF8B7EF0);
  static const Color secondaryAccent = Color(0xFF00D1FF); // Cyan
  static const Color tertiaryAccent = Color(0xFF00F5C4); // Turquoise

  /// États et feedbacks
  static const Color success = Color(0xFF00C897);
  static const Color warning = Color(0xFFFFB800);
  static const Color error = Color(0xFFFF4757);
  static const Color info = Color(0xFF00D1FF);

  /// Texte
  static const Color onBackground = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFFE8E8ED);
  static const Color onSurfaceVariant = Color(0xFFB4B4BE);
  static const Color onSurfaceMuted = Color(0xFF8A8A96);

  /// Surfaces et bordures
  static const Color outline = Color(0xFF3A3A48);
  static const Color outlineVariant = Color(0xFF2A2A36);

  // ==========================================
  // DÉGRADÉS
  // ==========================================

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accent, Color(0xFF8B5CF6)],
  );

  static const LinearGradient surfaceGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [surface, background],
  );

  // ==========================================
  // RAYONS & DIMENSIONS
  // ==========================================

  static const double radiusXs = 6;
  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 18;
  static const double radiusXl = 24;
  static const double radiusFull = 9999;

  // ==========================================
  // ESPACEMENTS (8pt system)
  // ==========================================

  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 16;
  static const double spaceLg = 24;
  static const double spaceXl = 32;
  static const double space2xl = 48;

  // ==========================================
  // OMBRES & GLOWS
  // ==========================================

  static List<BoxShadow> get shadowSm => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.3),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> get shadowMd => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.4),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get shadowLg => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.5),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> get glowAccent => [
    BoxShadow(
      color: accent.withValues(alpha: 0.4),
      blurRadius: 20,
      spreadRadius: 2,
    ),
  ];

  static List<BoxShadow> get glowSecondary => [
    BoxShadow(
      color: secondaryAccent.withValues(alpha: 0.4),
      blurRadius: 20,
      spreadRadius: 2,
    ),
  ];

  // ==========================================
  // THÈME FLUTTER (Material 3)
  // ==========================================

  // ==========================================
  // COULEURS THÈME CLAIR
  // ==========================================

  static const Color lightBackground = Color(0xFFF5F5FA);
  static const Color lightBackgroundDark = Color(0xFFECECF4);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF0F0F8);
  static const Color lightSurfaceVariant = Color(0xFFE8E8F0);

  static const Color lightOnBackground = Color(0xFF0B0B1A);
  static const Color lightOnSurface = Color(0xFF1A1A2E);
  static const Color lightOnSurfaceVariant = Color(0xFF4A4A6A);
  static const Color lightOnSurfaceMuted = Color(0xFF7A7A9A);

  static const Color lightOutline = Color(0xFFD0D0E0);
  static const Color lightOutlineVariant = Color(0xFFE0E0EE);

  // ==========================================
  // THÈME FLUTTER SOMBRE (Material 3)
  // ==========================================

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: accent,
        onPrimary: onBackground,
        primaryContainer: surface,
        onPrimaryContainer: onSurface,
        secondary: secondaryAccent,
        onSecondary: background,
        secondaryContainer: surfaceVariant,
        onSecondaryContainer: onSurface,
        tertiary: tertiaryAccent,
        surface: surface,
        onSurface: onSurface,
        surfaceContainerHighest: surfaceVariant,
        onSurfaceVariant: onSurfaceVariant,
        outline: outline,
        error: error,
        onError: onBackground,
      ),
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: onBackground,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: accent,
        unselectedItemColor: onSurfaceMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onBackground,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusFull),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
      ),
      iconTheme: const IconThemeData(color: onSurface, size: 24),
      dividerTheme: const DividerThemeData(color: outline, thickness: 1),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: outline,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: 0.2),
        trackHeight: 4,
      ),
    );
  }

  // ==========================================
  // THÈME FLUTTER CLAIR (Material 3)
  // ==========================================

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: accent,
        onPrimary: Color(0xFFFFFFFF),
        primaryContainer: lightSurfaceElevated,
        onPrimaryContainer: lightOnSurface,
        secondary: secondaryAccent,
        onSecondary: Color(0xFFFFFFFF),
        secondaryContainer: lightSurfaceVariant,
        onSecondaryContainer: lightOnSurface,
        tertiary: tertiaryAccent,
        surface: lightSurface,
        onSurface: lightOnSurface,
        surfaceContainerHighest: lightSurfaceVariant,
        onSurfaceVariant: lightOnSurfaceVariant,
        outline: lightOutline,
        error: error,
        onError: Color(0xFFFFFFFF),
      ),
      scaffoldBackgroundColor: lightBackground,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: lightOnBackground,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: lightSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: const BorderSide(color: lightOutline),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: lightSurface,
        selectedItemColor: accent,
        unselectedItemColor: lightOnSurfaceMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: const Color(0xFFFFFFFF),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusFull),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
      ),
      iconTheme: const IconThemeData(color: lightOnSurface, size: 24),
      dividerTheme: const DividerThemeData(color: lightOutline, thickness: 1),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: lightOutline,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: 0.15),
        trackHeight: 4,
      ),
    );
  }
}

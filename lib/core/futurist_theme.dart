import 'package:flutter/material.dart';

/// Thème semi-futuriste pour Mudoo
/// Palette néon, dégradés lumineux, effets glow
class FuturistTheme {
  // === COULEURS PRINCIPALES ===
  static const Color cardBackground = Color(0xFF1A1A2E);
  static const Color surfaceColor = Color(0xFF16213E);
  static const Color darkBackground = Color(0xFF0A0A0F);

  // === DÉGRADÉS NÉON ===
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6C5CE7), Color(0xFFA29BFE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient secondaryGradient = LinearGradient(
    colors: [Color(0xFF00D2FF), Color(0xFF3A7BD5)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFFF6B6B), Color(0xFF4ECDC4)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // === COULEURS NÉON ===
  static const Color neonPurple = Color(0xFF6C5CE7);
  static const Color neonBlue = Color(0xFF00D2FF);
  static const Color neonPink = Color(0xFFFF6B6B);
  static const Color neonGreen = Color(0xFF4ECDC4);
  static const Color neonOrange = Color(0xFFFFA500);

  // === THÈME SOMBRE ===
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0A0A0F),

      // === APP BAR ===
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.w300,
          letterSpacing: 1.2,
        ),
        iconTheme: IconThemeData(color: Colors.white, size: 28),
      ),

      // === CARDS ===
      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 8,
        shadowColor: neonPurple.withValues(alpha: 0.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),

      // === BOUTONS ===
      elevatedButtonTheme: ElevatedButtonThemeData(
        style:
            ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              foregroundColor: Colors.white,
              elevation: 0,
              shadowColor: neonBlue.withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            ).copyWith(
              overlayColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.pressed)) {
                  return neonBlue.withValues(alpha: 0.2);
                }
                return null;
              }),
            ),
      ),

      // === TEXT ===
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: Colors.white,
          fontSize: 32,
          fontWeight: FontWeight.w200,
          letterSpacing: 1.5,
        ),
        headlineMedium: TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.w300,
          letterSpacing: 1.2,
        ),
        bodyLarge: TextStyle(
          color: Colors.white70,
          fontSize: 16,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.5,
        ),
        bodyMedium: TextStyle(
          color: Colors.white60,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        labelLarge: TextStyle(
          color: neonBlue,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          letterSpacing: 1.0,
        ),
      ),

      // === BOTTOM NAVIGATION ===
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Color(0xFF0F0F1E),
        selectedItemColor: neonBlue,
        unselectedItemColor: Colors.white54,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
        ),
      ),

      // === ICONS ===
      iconTheme: const IconThemeData(color: Colors.white70, size: 24),

      // === INPUT DECORATION ===
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF16213E),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: neonPurple.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: neonBlue, width: 2),
        ),
        hintStyle: const TextStyle(
          color: Colors.white38,
          fontWeight: FontWeight.w400,
        ),
        labelStyle: const TextStyle(
          color: neonBlue,
          fontWeight: FontWeight.w500,
        ),
      ),

      // === FLOATING ACTION BUTTON ===
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: neonPurple,
        foregroundColor: Colors.white,
        elevation: 8,
        shape: CircleBorder(),
      ),
    );
  }

  // === WIDGETS PERSONNALISÉS ===

  /// Card flottante avec effet glow
  static Widget glowCard({
    required Widget child,
    Color? glowColor,
    double? elevation,
    EdgeInsetsGeometry? margin,
  }) {
    return Container(
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (glowColor ?? neonPurple).withValues(alpha: 0.3),
            blurRadius: 20,
            spreadRadius: 0,
            offset: const Offset(0, 8),
          ),
        ],
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: (glowColor ?? neonPurple).withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: child,
    );
  }

  /// Bouton néon avec effet glow
  static Widget neonButton({
    required String text,
    required VoidCallback onPressed,
    Gradient? gradient,
    double? width,
    double? height,
  }) {
    return Container(
      width: width,
      height: height ?? 50,
      decoration: BoxDecoration(
        gradient: gradient ?? primaryGradient,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: neonBlue.withValues(alpha: 0.4),
            blurRadius: 15,
            spreadRadius: 0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(25),
          onTap: onPressed,
          child: Center(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Icône avec effet glow
  static Widget glowIcon({
    required IconData icon,
    Color? color,
    double? size,
    VoidCallback? onTap,
  }) {
    return Container(
      width: size ?? 48,
      height: size ?? 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            (color ?? neonBlue).withValues(alpha: 0.3),
            Colors.transparent,
          ],
        ),
        border: Border.all(
          color: (color ?? neonBlue).withValues(alpha: 0.5),
          width: 2,
        ),
      ),
      child: Icon(icon, color: color ?? neonBlue, size: (size ?? 48) * 0.6),
    );
  }

  /// Barre de progression néon
  static Widget neonProgressBar({
    required double progress,
    Color? color,
    double height = 4,
  }) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(height / 2),
        color: Colors.white10,
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: progress.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(height / 2),
            gradient: LinearGradient(
              colors: [
                color ?? neonBlue,
                (color ?? neonBlue).withValues(alpha: 0.6),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: (color ?? neonBlue).withValues(alpha: 0.6),
                blurRadius: 8,
                spreadRadius: 0,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Badge de notification avec point lumineux
  static Widget notificationBadge({
    required Widget child,
    int count = 0,
    bool showDot = false,
  }) {
    return Stack(
      children: [
        child,
        if (count > 0)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: neonPink,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFF0A0A0F), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: neonPink.withValues(alpha: 0.6),
                    blurRadius: 8,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  count > 99 ? '99+' : count.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          )
        else if (showDot)
          Positioned(
            right: 2,
            top: 2,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: neonGreen,
                borderRadius: BorderRadius.circular(4),
                boxShadow: [
                  BoxShadow(
                    color: neonGreen.withValues(alpha: 0.8),
                    blurRadius: 6,
                    spreadRadius: 0,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

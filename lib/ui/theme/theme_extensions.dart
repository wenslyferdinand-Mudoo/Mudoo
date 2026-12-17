// cspell:disable
import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Extension sur BuildContext pour accéder facilement aux couleurs adaptatives
/// selon le thème actuel (clair/sombre)
extension ThemeContextExtension on BuildContext {
  /// Vérifie si le thème actuel est sombre
  bool get isDarkMode {
    final brightness = Theme.of(this).brightness;
    return brightness == Brightness.dark;
  }

  /// Couleur de fond adaptative
  Color get adaptiveBackground =>
      isDarkMode ? MudooTheme.background : MudooTheme.lightBackground;

  /// Couleur de surface adaptative
  Color get adaptiveSurface =>
      isDarkMode ? MudooTheme.surface : MudooTheme.lightSurface;

  /// Couleur de surface élevée adaptative
  Color get adaptiveSurfaceElevated =>
      isDarkMode ? MudooTheme.surfaceElevated : MudooTheme.lightSurfaceElevated;

  /// Couleur de surface variant adaptative
  Color get adaptiveSurfaceVariant =>
      isDarkMode ? MudooTheme.surfaceVariant : MudooTheme.lightSurfaceVariant;

  /// Couleur de texte principal adaptative
  Color get adaptiveText =>
      isDarkMode ? MudooTheme.onBackground : MudooTheme.lightOnBackground;

  /// Couleur de texte secondaire adaptative
  Color get adaptiveSecondaryText =>
      isDarkMode ? MudooTheme.onSurface : MudooTheme.lightOnSurface;

  /// Couleur de texte atténuée adaptative
  Color get adaptiveMutedText =>
      isDarkMode ? MudooTheme.onSurfaceMuted : MudooTheme.lightOnSurfaceMuted;

  /// Couleur d'accent adaptative
  Color get adaptiveAccent => MudooTheme.accent;

  /// Couleur d'accent avec transparence adaptative
  Color get adaptiveAccentWithAlpha => isDarkMode
      ? MudooTheme.accent.withValues(alpha: 0.1)
      : MudooTheme.accent.withValues(alpha: 0.06);

  /// Couleur de bordure adaptative
  Color get adaptiveOutline =>
      isDarkMode ? MudooTheme.outline : MudooTheme.lightOutline;

  /// Couleur de texte sur surface adaptative
  Color get adaptiveTextOnSurface =>
      isDarkMode ? MudooTheme.onSurface : MudooTheme.lightOnSurface;

  /// Couleur de texte variant adaptative
  Color get adaptiveTextVariant => isDarkMode
      ? MudooTheme.onSurfaceVariant
      : MudooTheme.lightOnSurfaceVariant;

  /// Décorations de carte adaptatives
  BoxDecoration get adaptiveCardDecoration => BoxDecoration(
    color: adaptiveSurface,
    borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
    border: Border.all(
      color: isDarkMode
          ? MudooTheme.surface.withValues(alpha: 0.3)
          : Colors.grey.shade200,
    ),
    boxShadow: isDarkMode
        ? [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ]
        : [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
  );

  /// Décorations légères adaptatives
  BoxDecoration get adaptiveLightDecoration => BoxDecoration(
    color: adaptiveSurface,
    borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
    border: Border.all(
      color: isDarkMode
          ? MudooTheme.surface.withValues(alpha: 0.2)
          : Colors.grey.shade100,
    ),
  );

  /// Couleur d'icône adaptative
  Color get adaptiveIconColor => isDarkMode
      ? MudooTheme.onSurface.withValues(alpha: 0.8)
      : MudooTheme.onBackground.withValues(alpha: 0.8);

  /// Couleur de progression adaptative
  Color get adaptiveProgressColor => MudooTheme.accent;

  /// Couleur d'erreur adaptative
  Color get adaptiveErrorColor => Colors.red.shade400;

  /// Couleur de succès adaptative
  Color get adaptiveSuccessColor => Colors.green.shade400;

  /// Couleur d'avertissement adaptative
  Color get adaptiveWarningColor => Colors.orange.shade400;

  /// Style de texte adaptatif pour les titres
  TextStyle get adaptiveTitleStyle =>
      TextStyle(color: adaptiveText, fontSize: 20, fontWeight: FontWeight.w600);

  /// Style de texte adaptatif pour le corps
  TextStyle get adaptiveBodyStyle => TextStyle(
    color: adaptiveSecondaryText,
    fontSize: 16,
    fontWeight: FontWeight.w400,
  );

  /// Style de texte adaptatif pour les légendes
  TextStyle get adaptiveCaptionStyle => TextStyle(
    color: adaptiveMutedText,
    fontSize: 12,
    fontWeight: FontWeight.w400,
  );
}

/// Extension sur Color pour obtenir des variantes adaptatives
extension ColorExtension on Color {
  /// Assombrit la couleur selon le thème
  Color darken([double amount = 0.1]) {
    final hsl = HSLColor.fromColor(this);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }

  /// Éclaircit la couleur selon le thème
  Color lighten([double amount = 0.1]) {
    final hsl = HSLColor.fromColor(this);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  /// Ajoute de la transparence de manière adaptative
  Color withAdaptiveAlpha(BuildContext context, [double alpha = 0.5]) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return withValues(alpha: isDark ? alpha * 0.8 : alpha);
  }
}

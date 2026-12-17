import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ============================================
/// LOCALE SERVICE — PERSISTENCE
/// ============================================
/// Service de persistance pour la langue utilisateur
/// Utilise SharedPreferences pour stockage local
/// 
/// Fallback: Kreyòl Ayisyen (ht) si aucune langue trouvée
class LocaleService {
  LocaleService._();

  static const String _kLocaleKey = 'mudoo_locale_v2';

  /// Supported locales
  static const List<Locale> supportedLocales = [
    Locale('ht'), // Haitian Creole (Primary)
    Locale('fr'), // French
    Locale('en'), // English
    Locale('es'), // Spanish
  ];

  /// Load saved locale from SharedPreferences
  /// Returns null if no locale saved (use default)
  static Future<Locale?> loadSavedLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_kLocaleKey);
      
      if (code == null) return null;
      
      // Verify code is supported
      if (supportedLocales.any((l) => l.languageCode == code)) {
        return Locale(code);
      }
    } catch (_) {
      // Silent failure - return null to use default
    }
    return null;
  }

  /// Save locale to SharedPreferences
  static Future<void> saveLocale(Locale locale) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLocaleKey, locale.languageCode);
    } catch (_) {
      // Silent failure
    }
  }

  /// Clear saved locale preference
  static Future<void> clearSavedLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kLocaleKey);
    } catch (_) {
      // Silent failure
    }
  }

  /// Resolve best supported locale from device locales
  /// Falls back to Haitian Creole (ht) if no match
  static Locale resolveLocale(List<Locale> deviceLocales) {
    for (final device in deviceLocales) {
      final match = supportedLocales.firstWhere(
        (l) => l.languageCode == device.languageCode,
        orElse: () => const Locale('__'),
      );
      if (match.languageCode != '__') return match;
    }
    return const Locale('ht'); // Default: Haitian Creole
  }

  /// Get display info for a language code
  static ({String flag, String name, String nativeName}) getLanguageInfo(String code) {
    return switch (code) {
      'ht' => (flag: '🇭🇹', name: 'Haitian Creole', nativeName: 'Kreyòl Ayisyen'),
      'fr' => (flag: '🇫🇷', name: 'French', nativeName: 'Français'),
      'es' => (flag: '🇪🇸', name: 'Spanish', nativeName: 'Español'),
      _ => (flag: '🇺🇸', name: 'English', nativeName: 'English'),
    };
  }
}

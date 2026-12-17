import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistence layer for the user's chosen language.
/// Used by [LocaleNotifier] to load/save the locale across app restarts.
class LanguageService {
  LanguageService._();

  static const String _kLocaleKey = 'mudoo_locale_lang';

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('fr'),
    Locale('ht'),
    Locale('es'),
  ];

  /// Loads the saved language code from SharedPreferences.
  /// Returns null if no language has been saved yet (use device locale).
  static Future<Locale?> loadSavedLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_kLocaleKey);
      if (code == null) return null;
      if (supportedLocales.any((l) => l.languageCode == code)) {
        return Locale(code);
      }
    } catch (_) {}
    return null;
  }

  /// Persists the chosen locale language code.
  static Future<void> saveLanguage(Locale locale) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLocaleKey, locale.languageCode);
    } catch (_) {}
  }

  /// Clears the saved language preference (revert to device locale).
  static Future<void> clearSavedLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kLocaleKey);
    } catch (_) {}
  }

  /// Resolves the best supported locale from a device locale list.
  /// Falls back to English if no match.
  static Locale resolveLocale(List<Locale> deviceLocales) {
    for (final device in deviceLocales) {
      final match = supportedLocales.firstWhere(
        (l) => l.languageCode == device.languageCode,
        orElse: () => const Locale('__'),
      );
      if (match.languageCode != '__') return match;
    }
    return const Locale('en');
  }

  /// Human-readable display name with flag for each supported language.
  static ({String flag, String name, String nativeName}) langInfo(String code) {
    return switch (code) {
      'fr' => (flag: '🇫🇷', name: 'French', nativeName: 'Français'),
      'ht' => (
        flag: '🇭🇹',
        name: 'Haitian Creole',
        nativeName: 'Kreyòl Ayisyen',
      ),
      'es' => (flag: '🇪🇸', name: 'Spanish', nativeName: 'Español'),
      _ => (flag: '🇺🇸', name: 'English', nativeName: 'English'),
    };
  }
}

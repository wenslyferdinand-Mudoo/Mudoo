import 'package:flutter/material.dart';
import 'locale_service.dart';

/// ============================================
/// LANGUAGE CONTROLLER — STATE GLOBAL
/// ============================================
/// Gestionnaire de langue ChangeNotifier pour Mudoo
/// Langue par défaut: Kreyòl Ayisyen (ht)
/// 
/// Usage:
/// ```dart
/// context.read<LanguageController>().changeLocale(const Locale('ht'));
/// ```
class LanguageController extends ChangeNotifier {
  Locale _locale = const Locale('ht'); // Default: Haitian Creole

  /// Get current locale
  Locale get locale => _locale;

  /// Get current language code
  String get currentCode => _locale.languageCode;

  /// Check if current locale is Haitian Creole
  bool get isHaitianCreole => _locale.languageCode == 'ht';

  /// Check if current locale is French
  bool get isFrench => _locale.languageCode == 'fr';

  /// Check if current locale is English
  bool get isEnglish => _locale.languageCode == 'en';

  /// Check if current locale is Spanish
  bool get isSpanish => _locale.languageCode == 'es';

  LanguageController() {
    _loadSavedLocale();
  }

  /// Load persisted locale on startup
  Future<void> _loadSavedLocale() async {
    final saved = await LocaleService.loadSavedLocale();
    if (saved != null) {
      _locale = saved;
      notifyListeners();
    }
  }

  /// Change app locale dynamically without restart
  /// Notifies all listeners to rebuild UI
  Future<void> changeLocale(Locale locale) async {
    if (_locale == locale) return;
    
    _locale = locale;
    await LocaleService.saveLocale(locale);
    notifyListeners();
  }

  /// Shorthand: Set to Haitian Creole
  Future<void> setHaitianCreole() => changeLocale(const Locale('ht'));

  /// Shorthand: Set to French
  Future<void> setFrench() => changeLocale(const Locale('fr'));

  /// Shorthand: Set to English
  Future<void> setEnglish() => changeLocale(const Locale('en'));

  /// Shorthand: Set to Spanish
  Future<void> setSpanish() => changeLocale(const Locale('es'));
}

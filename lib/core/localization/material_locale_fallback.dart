import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// ============================================
/// MATERIAL LOCALE FALLBACK — FIX CRITIQUE
/// ============================================
///
/// PROBLÈME: Flutter Material ne supporte pas Kreyòl Ayisyen (ht)
/// ERREUR: "No MaterialLocalizations found for ht"
///
/// SOLUTION: Stratégie de fallback français pour Material widgets
/// tout en gardant Kreyòl pour l'interface Mudoo
///
/// Usage dans MaterialApp:
/// ```dart
/// locale: MaterialLocaleFallback.resolve(mudooLocale),
/// ```
class MaterialLocaleFallback {
  MaterialLocaleFallback._();

  /// Fallback locale for Material widgets when Haitian Creole is selected
  static const Locale _materialFallback = Locale('fr');

  /// Resolves the locale to use for Material widgets
  ///
  /// Si l'utilisateur choisit Kreyòl (ht), les widgets Material
  /// utilisent Français (fr) pour éviter le crash
  ///
  /// Logique:
  /// - ht → fr (fallback Material)
  /// - fr → fr
  /// - en → en
  /// - es → es
  static Locale resolve(Locale mudooLocale) {
    final code = mudooLocale.languageCode;

    // Haitian Creole not supported by MaterialLocalizations
    // Use French as fallback for Material widgets
    if (code == 'ht') {
      return _materialFallback;
    }

    // Other locales are natively supported
    return mudooLocale;
  }

  /// Check if locale requires Material fallback
  static bool requiresFallback(Locale locale) {
    return locale.languageCode == 'ht';
  }

  /// Get the display locale (what user sees) vs Material locale (internal)
  static ({Locale display, Locale material}) getLocales(Locale userLocale) {
    return (display: userLocale, material: resolve(userLocale));
  }
}

/// Extension helper for BuildContext
extension MaterialLocaleExtension on BuildContext {
  /// Get the locale for Mudoo UI (Kreyòl Ayisyen supported)
  Locale get mudooLocale {
    final materialLocale = Localizations.localeOf(this);

    // If Material is using French fallback, user might have chosen Haitian Creole
    // We need to check the actual app locale from LanguageController
    // This is a helper - actual locale should come from your state management
    return materialLocale;
  }

  /// Get the locale for Material widgets (with fallback applied)
  Locale get materialLocale => Localizations.localeOf(this);
}

/// ============================================
/// MUDOO MATERIAL LOCALIZATIONS DELEGATE
/// ============================================
///
/// Remplace GlobalMaterialLocalizations.delegate.
/// Supporte TOUTES les locales, dont ht (Kreyòl).
/// Pour ht, charge les strings Material en français (fr).
///
/// POURQUOI: GlobalMaterialLocalizations ne supporte pas ht,
/// et DefaultMaterialLocalizations ne supporte que en.
/// Ce delegate est la seule solution sans crash.
class MudooMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const MudooMaterialLocalizationsDelegate();

  static const Locale _htFallback = Locale('fr');

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    final effectiveLocale = locale.languageCode == 'ht' ? _htFallback : locale;

    if (GlobalMaterialLocalizations.delegate.isSupported(effectiveLocale)) {
      return GlobalMaterialLocalizations.delegate.load(effectiveLocale);
    }
    return DefaultMaterialLocalizations.delegate.load(const Locale('en'));
  }

  @override
  bool shouldReload(MudooMaterialLocalizationsDelegate old) => false;
}

/// ============================================
/// MUDOO CUPERTINO LOCALIZATIONS DELEGATE
/// ============================================
///
/// Même logique que MudooMaterialLocalizationsDelegate
/// pour les widgets Cupertino (DatePicker, etc.)
class MuduoCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const MuduoCupertinoLocalizationsDelegate();

  static const Locale _htFallback = Locale('fr');

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<CupertinoLocalizations> load(Locale locale) {
    final effectiveLocale = locale.languageCode == 'ht' ? _htFallback : locale;

    if (GlobalCupertinoLocalizations.delegate.isSupported(effectiveLocale)) {
      return GlobalCupertinoLocalizations.delegate.load(effectiveLocale);
    }
    return DefaultCupertinoLocalizations.delegate.load(const Locale('en'));
  }

  @override
  bool shouldReload(MuduoCupertinoLocalizationsDelegate old) => false;
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/localization/locale_service.dart';
import '../core/services/notification_service.dart';

/// Global locale provider — watched by MaterialApp to trigger full UI rebuild
/// on language change.
///
/// Langue par défaut: Kreyòl Ayisyen (ht)
final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>(
  (ref) => LocaleNotifier(),
);

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier() : super(const Locale('ht')) {
    // Default: Haitian Creole
    _loadSaved();
  }

  /// Load persisted language on startup.
  Future<void> _loadSaved() async {
    final saved = await LocaleService.loadSavedLocale();
    if (saved != null && mounted) {
      state = saved;
      NotificationService().setLocale(saved.languageCode);
    }
  }

  /// Change the app locale and persist the choice.
  Future<void> setLocale(Locale locale) async {
    if (state == locale) return;
    state = locale;
    await LocaleService.saveLocale(locale);
    NotificationService().setLocale(locale.languageCode);
  }

  /// Shorthand helpers
  Future<void> setEnglish() => setLocale(const Locale('en'));
  Future<void> setFrench() => setLocale(const Locale('fr'));
  Future<void> setHaitianCreole() => setLocale(const Locale('ht'));
  Future<void> setSpanish() => setLocale(const Locale('es'));

  String get currentCode => state.languageCode;
  bool get isFrench => state.languageCode == 'fr';
  bool get isEnglish => state.languageCode == 'en';
  bool get isHaitianCreole => state.languageCode == 'ht';
  bool get isSpanish => state.languageCode == 'es';
}

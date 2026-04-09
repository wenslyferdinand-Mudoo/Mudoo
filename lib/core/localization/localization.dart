/// ============================================
/// CORE LOCALIZATION — BARREL EXPORT
/// ============================================
///
/// Exporte tous les modules de localisation pour Mudoo:
/// - LanguageController: Gestionnaire d'état ChangeNotifier
/// - LocaleService: Persistance SharedPreferences
/// - MaterialLocaleFallback: Stratégie fallback pour Material widgets

library localization;

export 'language_controller.dart';
export 'locale_service.dart';
export 'material_locale_fallback.dart';

import 'package:shared_preferences/shared_preferences.dart';

/// Service de persistance pour l'état des widgets Mudoo (activé / désactivé).
/// Clé préfixe : mudoo_widget_enabled_<id>
class WidgetSettingsService {
  WidgetSettingsService._();

  static const String _prefix = 'mudoo_widget_enabled_';

  static const String idQuickActions = 'quick_actions';
  static const String idPlayerFull = 'player_full';
  static const String idPlayerMini = 'player_mini';

  static const List<String> allIds = [
    idQuickActions,
    idPlayerFull,
    idPlayerMini,
  ];

  static Future<bool> isEnabled(String widgetId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('$_prefix$widgetId') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setEnabled(String widgetId, {required bool value}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('$_prefix$widgetId', value);
    } catch (_) {}
  }

  /// Charge l'état de tous les widgets en une seule lecture.
  static Future<Map<String, bool>> loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return {
        for (final id in allIds) id: prefs.getBool('$_prefix$id') ?? false,
      };
    } catch (_) {
      return {for (final id in allIds) id: false};
    }
  }
}

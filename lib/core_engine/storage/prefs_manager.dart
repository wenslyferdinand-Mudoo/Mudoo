import 'package:shared_preferences/shared_preferences.dart';

/// Manager for SharedPreferences storage.
/// Handles simple key-value persistence for app settings and lightweight data.
class PrefsManager {
  static final PrefsManager _instance = PrefsManager._internal();
  SharedPreferences? _prefs;

  factory PrefsManager() => _instance;

  PrefsManager._internal();

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get prefs {
    if (_prefs == null) {
      throw StateError('PrefsManager not initialized. Call init() first.');
    }
    return _prefs!;
  }

  // String operations
  String? getString(String key) => prefs.getString(key);
  Future<bool> setString(String key, String value) => prefs.setString(key, value);

  // Int operations
  int? getInt(String key) => prefs.getInt(key);
  Future<bool> setInt(String key, int value) => prefs.setInt(key, value);

  // Bool operations
  bool getBool(String key, {bool defaultValue = false}) =>
      prefs.getBool(key) ?? defaultValue;
  Future<bool> setBool(String key, bool value) => prefs.setBool(key, value);

  // Double operations
  double? getDouble(String key) => prefs.getDouble(key);
  Future<bool> setDouble(String key, double value) => prefs.setDouble(key, value);

  // String list operations
  List<String>? getStringList(String key) => prefs.getStringList(key);
  Future<bool> setStringList(String key, List<String> value) =>
      prefs.setStringList(key, value);

  // Remove and clear
  Future<bool> remove(String key) => prefs.remove(key);
  Future<bool> clear() => prefs.clear();

  // Check existence
  bool hasKey(String key) => prefs.containsKey(key);

  // App-specific helpers

  /// Last session timestamp
  DateTime? get lastSession {
    final timestamp = getInt('last_session_timestamp');
    return timestamp != null
        ? DateTime.fromMillisecondsSinceEpoch(timestamp)
        : null;
  }

  Future<void> setLastSession(DateTime time) async {
    await setInt('last_session_timestamp', time.millisecondsSinceEpoch);
  }

  /// User preferences
  String? get preferredTheme => getString('preferred_theme');
  Future<void> setPreferredTheme(String theme) => setString('preferred_theme', theme);

  String? get preferredLanguage => getString('preferred_language');
  Future<void> setPreferredLanguage(String lang) => setString('preferred_language', lang);

  /// Playback settings
  double get volume => getDouble('playback_volume') ?? 1.0;
  Future<void> setVolume(double volume) => setDouble('playback_volume', volume);

  bool get shuffleEnabled => getBool('shuffle_enabled');
  Future<void> setShuffleEnabled(bool enabled) => setBool('shuffle_enabled', enabled);

  String? get repeatMode => getString('repeat_mode');
  Future<void> setRepeatMode(String mode) => setString('repeat_mode', mode);
}

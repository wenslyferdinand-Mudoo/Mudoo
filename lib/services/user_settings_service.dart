import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/logger.dart';

/// ============================================================
/// USER SETTINGS SERVICE — Unified auto-save (Singleton)
/// ============================================================
/// All app-level user settings in one place.
/// Every setter immediately persists to SharedPreferences.
/// UI observes via ValueNotifier fields.
///
/// Covered settings:
///  - Theme (dark/light/system)
///  - Language code (en/fr/ht/es)
///  - Crossfade duration (seconds)
///  - Audio normalization
///  - Auto-stop timer
///  - Playback speed default
///  - Sleep timer
///  - Skip silence
///  - Show lyrics by default
///  - Notification controls enabled
///  - High quality cover art
///  - Cache size limit (MB)
///  - Compact mode
///  - Widget settings enabled
/// ============================================================
class UserSettingsService {
  static final UserSettingsService _instance = UserSettingsService._internal();
  factory UserSettingsService() => _instance;
  UserSettingsService._internal();

  // ignore: prefer_constructors_over_static_methods
  static UserSettingsService get instance => UserSettingsService();

  SharedPreferences? _prefs;
  bool _initialized = false;
  bool get isInitialized => _initialized;

  // ── Keys ──────────────────────────────────────────────────
  static const _kTheme = 'setting_theme';
  static const _kLanguage = 'setting_language';
  static const _kCrossfade = 'setting_crossfade';
  static const _kNormalization = 'setting_normalization';
  static const _kAutoStop = 'setting_auto_stop';
  static const _kDefaultSpeed = 'setting_default_speed';
  static const _kSleepTimer = 'setting_sleep_timer';
  static const _kSkipSilence = 'setting_skip_silence';
  static const _kShowLyrics = 'setting_show_lyrics';
  static const _kNotifControls = 'setting_notif_controls';
  static const _kHQCover = 'setting_hq_cover';
  static const _kCacheLimit = 'setting_cache_limit_mb';
  static const _kCompactMode = 'setting_compact_mode';
  static const _kWidget = 'setting_widget_enabled';
  static const _kHaptic = 'setting_haptic';

  // ── ValueNotifiers (reactive) ─────────────────────────────
  final ValueNotifier<String> theme = ValueNotifier<String>('dark');
  final ValueNotifier<String> language = ValueNotifier<String>('en');
  final ValueNotifier<int> crossfadeSecs = ValueNotifier<int>(0);
  final ValueNotifier<bool> normalization = ValueNotifier<bool>(false);
  final ValueNotifier<bool> autoStop = ValueNotifier<bool>(false);
  final ValueNotifier<double> defaultSpeed = ValueNotifier<double>(1.0);
  final ValueNotifier<int> sleepTimerMinutes = ValueNotifier<int>(0);
  final ValueNotifier<bool> skipSilence = ValueNotifier<bool>(false);
  final ValueNotifier<bool> showLyricsByDefault = ValueNotifier<bool>(true);
  final ValueNotifier<bool> notificationControls = ValueNotifier<bool>(true);
  final ValueNotifier<bool> highQualityCover = ValueNotifier<bool>(true);
  final ValueNotifier<int> cacheLimitMb = ValueNotifier<int>(512);
  final ValueNotifier<bool> compactMode = ValueNotifier<bool>(false);
  final ValueNotifier<bool> widgetEnabled = ValueNotifier<bool>(true);
  final ValueNotifier<bool> hapticFeedback = ValueNotifier<bool>(true);

  // ── Lifecycle ─────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      _prefs = await SharedPreferences.getInstance();
      _loadAll();
      _initialized = true;
      Logger.info('UserSettingsService initialized');
    } catch (e) {
      Logger.error('UserSettingsService init error: $e');
      _initialized = true;
    }
  }

  void _loadAll() {
    final p = _prefs!;
    theme.value = p.getString(_kTheme) ?? 'dark';
    language.value = p.getString(_kLanguage) ?? 'en';
    crossfadeSecs.value = p.getInt(_kCrossfade) ?? 0;
    normalization.value = p.getBool(_kNormalization) ?? false;
    autoStop.value = p.getBool(_kAutoStop) ?? false;
    defaultSpeed.value = p.getDouble(_kDefaultSpeed) ?? 1.0;
    sleepTimerMinutes.value = p.getInt(_kSleepTimer) ?? 0;
    skipSilence.value = p.getBool(_kSkipSilence) ?? false;
    showLyricsByDefault.value = p.getBool(_kShowLyrics) ?? true;
    notificationControls.value = p.getBool(_kNotifControls) ?? true;
    highQualityCover.value = p.getBool(_kHQCover) ?? true;
    cacheLimitMb.value = p.getInt(_kCacheLimit) ?? 512;
    compactMode.value = p.getBool(_kCompactMode) ?? false;
    widgetEnabled.value = p.getBool(_kWidget) ?? true;
    hapticFeedback.value = p.getBool(_kHaptic) ?? true;
  }

  // ── Setters (each auto-saves) ─────────────────────────────

  Future<void> setTheme(String value) async {
    theme.value = value;
    await _prefs?.setString(_kTheme, value);
    Logger.debug('Setting saved: theme=$value');
  }

  Future<void> setLanguage(String value) async {
    language.value = value;
    await _prefs?.setString(_kLanguage, value);
    Logger.debug('Setting saved: language=$value');
  }

  Future<void> setCrossfade(int seconds) async {
    crossfadeSecs.value = seconds;
    await _prefs?.setInt(_kCrossfade, seconds);
    Logger.debug('Setting saved: crossfade=$seconds');
  }

  Future<void> setNormalization(bool value) async {
    normalization.value = value;
    await _prefs?.setBool(_kNormalization, value);
  }

  Future<void> setAutoStop(bool value) async {
    autoStop.value = value;
    await _prefs?.setBool(_kAutoStop, value);
  }

  Future<void> setDefaultSpeed(double value) async {
    defaultSpeed.value = value;
    await _prefs?.setDouble(_kDefaultSpeed, value);
  }

  Future<void> setSleepTimer(int minutes) async {
    sleepTimerMinutes.value = minutes;
    await _prefs?.setInt(_kSleepTimer, minutes);
  }

  Future<void> setSkipSilence(bool value) async {
    skipSilence.value = value;
    await _prefs?.setBool(_kSkipSilence, value);
  }

  Future<void> setShowLyricsByDefault(bool value) async {
    showLyricsByDefault.value = value;
    await _prefs?.setBool(_kShowLyrics, value);
  }

  Future<void> setNotificationControls(bool value) async {
    notificationControls.value = value;
    await _prefs?.setBool(_kNotifControls, value);
  }

  Future<void> setHighQualityCover(bool value) async {
    highQualityCover.value = value;
    await _prefs?.setBool(_kHQCover, value);
  }

  Future<void> setCacheLimit(int mb) async {
    cacheLimitMb.value = mb;
    await _prefs?.setInt(_kCacheLimit, mb);
  }

  Future<void> setCompactMode(bool value) async {
    compactMode.value = value;
    await _prefs?.setBool(_kCompactMode, value);
  }

  Future<void> setWidgetEnabled(bool value) async {
    widgetEnabled.value = value;
    await _prefs?.setBool(_kWidget, value);
  }

  Future<void> setHapticFeedback(bool value) async {
    hapticFeedback.value = value;
    await _prefs?.setBool(_kHaptic, value);
  }

  // ── Generic key/value (for custom settings) ───────────────

  Future<void> setRaw(String key, dynamic value) async {
    final p = _prefs;
    if (p == null) return;
    if (value is bool) {
      await p.setBool(key, value);
    } else if (value is int) {
      await p.setInt(key, value);
    } else if (value is double) {
      await p.setDouble(key, value);
    } else if (value is String) {
      await p.setString(key, value);
    }
    Logger.debug('Setting saved: $key=$value');
  }

  T? getRaw<T>(String key) => _prefs?.get(key) as T?;

  // ── Utilities ─────────────────────────────────────────────

  /// Reset all settings to factory defaults. AUTO-SAVES.
  Future<void> resetAll() async {
    await Future.wait([
      setTheme('dark'),
      setLanguage('en'),
      setCrossfade(0),
      setNormalization(false),
      setAutoStop(false),
      setDefaultSpeed(1.0),
      setSleepTimer(0),
      setSkipSilence(false),
      setShowLyricsByDefault(true),
      setNotificationControls(true),
      setHighQualityCover(true),
      setCacheLimit(512),
      setCompactMode(false),
      setWidgetEnabled(true),
      setHapticFeedback(true),
    ]);
    Logger.info('UserSettingsService: all settings reset to defaults');
  }

  /// Snapshot of all current settings as a map.
  Map<String, dynamic> snapshot() => {
    'theme': theme.value,
    'language': language.value,
    'crossfadeSecs': crossfadeSecs.value,
    'normalization': normalization.value,
    'autoStop': autoStop.value,
    'defaultSpeed': defaultSpeed.value,
    'sleepTimerMinutes': sleepTimerMinutes.value,
    'skipSilence': skipSilence.value,
    'showLyricsByDefault': showLyricsByDefault.value,
    'notificationControls': notificationControls.value,
    'highQualityCover': highQualityCover.value,
    'cacheLimitMb': cacheLimitMb.value,
    'compactMode': compactMode.value,
    'widgetEnabled': widgetEnabled.value,
    'hapticFeedback': hapticFeedback.value,
  };
}

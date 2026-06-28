// cspell:disable
/// ============================================================
/// APP CONFIG — Global application constants & configuration
/// Single source of truth for all app-wide parameters
/// ============================================================
class AppConfig {
  AppConfig._();

  // ── App Identity ──────────────────────────────────────────
  static const String appName = 'Mudoo';
  static const String appVersion = '1.0.0';
  static const int buildNumber = 1;
  static const String packageId = 'com.mudoo.app';

  // ── Database ──────────────────────────────────────────────
  static const String dbName = 'mudoo_library.db';
  static const int dbVersion = 1;
  static const String hiveBoxTracks = 'mudoo_tracks_box';
  static const String hiveBoxSettings = 'mudoo_settings_box';
  static const String hiveBoxPlaylists = 'mudoo_playlists_box';

  // ── Audio ─────────────────────────────────────────────────
  static const int maxQueueSize = 500;
  static const Duration audioFadeInDuration = Duration(milliseconds: 300);
  static const Duration audioFadeOutDuration = Duration(milliseconds: 500);
  static const double defaultVolume = 1.0;
  static const double defaultSpeed = 1.0;
  static const Duration seekStepShort = Duration(seconds: 10);
  static const Duration seekStepLong = Duration(seconds: 30);

  // ── Library & Scan ────────────────────────────────────────
  static const int maxRecentTracks = 50;
  static const int maxTopTracks = 30;
  static const int scanBatchSize = 50;
  static const Duration libraryCacheMaxAge = Duration(hours: 24);
  static const List<String> supportedFormats = [
    '.mp3',
    '.flac',
    '.m4a',
    '.aac',
    '.ogg',
    '.opus',
    '.wav',
    '.wma',
  ];

  // ── Notification Channels ─────────────────────────────────
  static const String notifChannelPlayback = 'mudoo_playback';
  static const String notifChannelScan = 'mudoo_scan';
  static const String notifChannelAlert = 'mudoo_alert';
  static const int notifIdPlayback = 1001;
  static const int notifIdScan = 1002;
  static const int notifIdScanComplete = 1003;
  static const int notifIdDuplicate = 1004;

  // ── Network ───────────────────────────────────────────────
  static const Duration httpConnectTimeout = Duration(seconds: 10);
  static const Duration httpReceiveTimeout = Duration(seconds: 30);
  static const int httpMaxRetries = 3;

  // ── UI ────────────────────────────────────────────────────
  static const Duration animationFast = Duration(milliseconds: 150);
  static const Duration animationNormal = Duration(milliseconds: 300);
  static const Duration animationSlow = Duration(milliseconds: 500);
  static const double miniPlayerHeight = 78.0;
  static const double bottomNavHeight = 64.0;
}

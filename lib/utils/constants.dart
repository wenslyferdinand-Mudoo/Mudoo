/// App-wide constants for Mudoo.
class AppConstants {
  // App info
  static const String appName = 'Mudoo';
  static const String appVersion = '1.0.0';
  static const String packageName = 'com.mudoo.player';

  // Audio
  static const int defaultSampleRate = 44100;
  static const int defaultBitRate = 128000;
  static const double defaultVolume = 1.0;

  // Playback
  static const Duration crossfadeDuration = Duration(seconds: 2);
  static const Duration seekStep = Duration(seconds: 10);
  static const Duration minScrobbleTime = Duration(seconds: 30);

  // Storage
  static const int maxCacheSizeMB = 500;
  static const int maxStateHistory = 1000;

  // Timeouts
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration scanTimeout = Duration(minutes: 5);

  // UI
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;
  static const double borderRadius = 12.0;

  // State detection thresholds
  static const int deepListeningMinMinutes = 45;
  static const int focusModeMinMinutes = 30;
  static const double workoutBpmThreshold = 120.0;
  static const double highSkipRateThreshold = 0.4;
  static const double lowSkipRateThreshold = 0.1;

  // Resource management
  static const double batteryLowThreshold = 0.2;
  static const double cpuHighThreshold = 0.8;
}

/// Default playlist names
class DefaultPlaylists {
  static const String favorites = 'Favorites';
  static const String recentlyPlayed = 'Recently Played';
  static const String mostPlayed = 'Most Played';
  static const String newAdditions = 'New Additions';
}

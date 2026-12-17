// cspell:disable
// ============================================================
// ENVIRONMENT — Runtime environment management
// Controls debug/staging/production behaviour
// ============================================================

/// Available runtime environments
enum AppEnvironment { dev, staging, prod }

/// Singleton environment controller
class Env {
  Env._();

  static AppEnvironment _current = AppEnvironment.prod;

  /// Current active environment
  static AppEnvironment get current => _current;

  /// Override environment — call before runApp() in debug builds
  static set environment(AppEnvironment env) => _current = env;

  // ── Shortcuts ─────────────────────────────────────────────
  static bool get isDev => _current == AppEnvironment.dev;
  static bool get isStaging => _current == AppEnvironment.staging;
  static bool get isProd => _current == AppEnvironment.prod;
  static bool get isDebugMode => isDev || isStaging;

  // ── Feature Flags ─────────────────────────────────────────
  /// Enable verbose logging (dev + staging)
  static bool get verboseLogging => isDebugMode;

  /// Enable performance overlay
  static bool get showPerformanceOverlay => isDev;

  /// Allow Firebase Analytics in current env
  static bool get analyticsEnabled => !isDev;

  /// Enable crash reporting
  static bool get crashReportingEnabled => isProd;

  /// Enable remote config
  static bool get remoteConfigEnabled => !isDev;

  // ── API Endpoints base ────────────────────────────────────
  static String get apiBaseUrl {
    return switch (_current) {
      AppEnvironment.dev => 'https://dev-api.mudoo.app/v1',
      AppEnvironment.staging => 'https://staging-api.mudoo.app/v1',
      AppEnvironment.prod => 'https://api.mudoo.app/v1',
    };
  }
}

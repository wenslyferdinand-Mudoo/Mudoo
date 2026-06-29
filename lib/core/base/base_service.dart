// cspell:disable
// ============================================================
// BASE SERVICE — Lifecycle contract for all Mudoo services
// All singleton services should extend this.
// ============================================================

/// Abstract lifecycle contract for application services.
///
/// Usage:
/// ```dart
/// class MyService extends BaseService {
///   @override
///   Future<void> initialize() async { ... }
/// }
/// ```
abstract class BaseService {
  bool _initialized = false;

  /// Whether this service has completed initialization.
  bool get isInitialized => _initialized;

  /// Initialize the service. Idempotent — safe to call multiple times.
  /// Implementations must call [markInitialized] when done.
  Future<void> initialize();

  /// Mark this service as initialized.
  /// Call at the END of a successful [initialize] override.
  void markInitialized() => _initialized = true;

  /// Reset initialization state (for testing or re-init flows).
  void resetInitialization() => _initialized = false;

  /// Optional cleanup — override for services that hold resources.
  Future<void> dispose() async {}
}

/// Mixin for services that expose a health check.
mixin HealthCheckable {
  /// Returns true if the service is operational.
  Future<bool> healthCheck();
}

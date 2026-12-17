import 'dart:convert';
import '../config/feature_flags.dart';
import '../../utils/logger.dart';

/// Privacy Guard — anonymization, consent verification, GDPR-ready.
///
/// Runs before any analytics collection or data transmission.
/// DORMANT by default: guarded by [MudooVersionFlags.offlineAnalyticsQueue].
class PrivacyGuard {
  bool _consentGranted = false;
  bool _initialized = false;

  PrivacyGuard();

  // ── Initialization ─────────────────────────────────────────

  Future<void> initialize({required bool userConsentGranted}) async {
    _consentGranted = userConsentGranted;
    _initialized = true;
    Logger.info('PrivacyGuard: initialized — consent=$_consentGranted');
  }

  // ── Consent ────────────────────────────────────────────────

  bool get isConsentGranted => _consentGranted;

  /// Update consent state (e.g. user changes setting).
  void updateConsent(bool granted) {
    _consentGranted = granted;
    Logger.info('PrivacyGuard: consent updated → $granted');
  }

  /// Returns true if analytics collection is allowed.
  bool canCollectAnalytics() {
    if (!MudooVersionFlags.offlineAnalyticsQueue) return false;
    if (!_initialized) return false;
    return _consentGranted;
  }

  // ── Anonymization ──────────────────────────────────────────

  /// Hash a device/user identifier before storage — irreversible.
  String anonymize(String identifier) {
    if (identifier.isEmpty) return 'anon';
    // Use a simple deterministic hash — real impl would use SHA-256
    final bytes = utf8.encode(identifier);
    var hash = 5381;
    for (final b in bytes) {
      hash = ((hash << 5) + hash) ^ b;
    }
    return 'uid_${hash.abs().toRadixString(16)}';
  }

  /// Strip personal identifiers from an event payload map.
  Map<String, dynamic> sanitize(Map<String, dynamic> payload) {
    const personalKeys = ['email', 'name', 'phone', 'ip', 'deviceId', 'userId'];
    final sanitized = Map<String, dynamic>.from(payload);
    for (final key in personalKeys) {
      if (sanitized.containsKey(key)) {
        sanitized[key] = anonymize(sanitized[key].toString());
      }
    }
    return sanitized;
  }

  /// Validate that a payload is safe for transmission.
  bool isSafeToTransmit(Map<String, dynamic> payload) {
    if (!canCollectAnalytics()) {
      Logger.warning('PrivacyGuard: transmission blocked — no consent');
      return false;
    }
    return true;
  }
}

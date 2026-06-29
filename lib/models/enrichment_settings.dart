// cspell:disable
import '../services/user_settings_service.dart';

/// ================================================================
/// ENRICHMENT SETTINGS — persisted via UserSettingsService.setRaw
/// ================================================================
///
/// Keys are prefixed with 'enrichment_' to avoid collisions.
///
/// Default values:
///   autoEnrichment  → true   (run enrichment automatically)
///   downloadCovers  → true   (download HD covers)
///   gemmaAnalysis   → false  (opt-in — Gemma may not be loaded)
///   wifiOnly        → true   (respect metered connections)
///   chargingOnly    → false  (no charging restriction by default)
///   autoOnScan      → true   (restart enrichment after library scan)
class EnrichmentSettings {
  static const _kAuto      = 'enrichment_auto';
  static const _kCovers    = 'enrichment_covers';
  static const _kGemma     = 'enrichment_gemma';
  static const _kWifiOnly  = 'enrichment_wifi_only';
  static const _kCharging  = 'enrichment_charging_only';
  static const _kAutoScan  = 'enrichment_auto_on_scan';

  final _s = UserSettingsService.instance;

  // ── Getters ───────────────────────────────────────────────

  bool get autoEnrichment => _s.getRaw<bool>(_kAuto)     ?? true;
  bool get downloadCovers => _s.getRaw<bool>(_kCovers)   ?? true;
  bool get gemmaAnalysis  => _s.getRaw<bool>(_kGemma)    ?? true;
  bool get wifiOnly       => _s.getRaw<bool>(_kWifiOnly) ?? false;
  bool get chargingOnly   => _s.getRaw<bool>(_kCharging) ?? false;
  bool get autoOnScan     => _s.getRaw<bool>(_kAutoScan) ?? true;

  // ── Setters ───────────────────────────────────────────────

  Future<void> setAutoEnrichment(bool v) => _s.setRaw(_kAuto,     v);
  Future<void> setDownloadCovers(bool v) => _s.setRaw(_kCovers,   v);
  Future<void> setGemmaAnalysis(bool v)  => _s.setRaw(_kGemma,    v);
  Future<void> setWifiOnly(bool v)       => _s.setRaw(_kWifiOnly, v);
  Future<void> setChargingOnly(bool v)   => _s.setRaw(_kCharging, v);
  Future<void> setAutoOnScan(bool v)     => _s.setRaw(_kAutoScan, v);
}

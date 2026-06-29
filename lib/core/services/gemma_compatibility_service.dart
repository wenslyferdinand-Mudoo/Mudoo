// cspell:disable
import 'package:flutter/services.dart';
import '../models/gemma_models.dart';

/// Checks device compatibility for local Gemma inference.
/// All processing is local — no external API (per RULES.md PRIVACY).
class GemmaCompatibilityService {
  static final GemmaCompatibilityService _instance =
      GemmaCompatibilityService._internal();
  factory GemmaCompatibilityService() => _instance;
  GemmaCompatibilityService._internal();

  static const _channel = MethodChannel('com.mudoo.player/gemma');

  GemmaCompatibilityReport? _cachedReport;

  /// Returns cached result if available, otherwise runs device check.
  Future<GemmaCompatibilityReport> getReport({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedReport != null) return _cachedReport!;
    return checkCompatibility();
  }

  /// Runs a full compatibility check: RAM, storage, CPU, Android version, benchmark.
  Future<GemmaCompatibilityReport> checkCompatibility() async {
    try {
      final raw =
          await _channel.invokeMethod<Map<Object?, Object?>>('checkCompatibility');
      if (raw == null) return _unsupported('Empty response from native layer');
      _cachedReport = GemmaCompatibilityReport.fromMap(raw);
      return _cachedReport!;
    } on PlatformException catch (e) {
      return _unsupported('Platform error: ${e.message}');
    } catch (e) {
      return _unsupported('Unexpected error: $e');
    }
  }

  void clearCache() => _cachedReport = null;

  static GemmaCompatibilityReport _unsupported(String warning) {
    return GemmaCompatibilityReport(
      level: GemmaCapabilityLevel.none,
      recommendedModel: null,
      warning: warning,
      benchmarkResult: GemmaBenchmarkResult.unsupported,
      ramTotalGb: 0,
      ramAvailableGb: 0,
      freeStorageGb: 0,
      cpuCores: 0,
      cpuAbi: 'unknown',
      androidVersion: 0,
    );
  }
}

import '../storage/prefs_manager.dart';
import '../../utils/logger.dart';

/// A feature flag definition with metadata.
class FeatureFlag {
  final String key;
  final String description;
  final bool defaultValue;

  const FeatureFlag({
    required this.key,
    required this.description,
    required this.defaultValue,
  });
}

/// Central registry of all Mudoo feature flags.
/// Flags can be toggled locally without app update.
class MudooFeatures {
  static const incrementalScan = FeatureFlag(
    key: 'feature_incremental_scan',
    description: 'Scan only new/changed files instead of full library rescan',
    defaultValue: true,
  );

  static const musicDnaAnalysis = FeatureFlag(
    key: 'feature_music_dna',
    description: 'Build acoustic DNA profiles for tracks (similarity matching)',
    defaultValue: true,
  );

  static const moodDetection = FeatureFlag(
    key: 'feature_mood_detection',
    description: 'Detect listening mood and adapt UI accordingly',
    defaultValue: true,
  );

  static const listeningPrediction = FeatureFlag(
    key: 'feature_listening_prediction',
    description: 'Predict next tracks and moods based on history',
    defaultValue: true,
  );

  static const selfOptimization = FeatureFlag(
    key: 'feature_self_optimization',
    description: 'Auto-tune scheduler priorities based on usage patterns',
    defaultValue: false,
  );

  static const backgroundMaintenance = FeatureFlag(
    key: 'feature_background_maintenance',
    description: 'Run cleanup and index rebuild tasks in the background',
    defaultValue: true,
  );

  static const performanceProfiling = FeatureFlag(
    key: 'feature_performance_profiling',
    description: 'Profile workflow execution times for local telemetry',
    defaultValue: true,
  );

  static const workflowHealthMonitoring = FeatureFlag(
    key: 'feature_workflow_health',
    description: 'Monitor workflow success/failure rates and emit health events',
    defaultValue: true,
  );

  /// All flags for iteration.
  static const all = [
    incrementalScan,
    musicDnaAnalysis,
    moodDetection,
    listeningPrediction,
    selfOptimization,
    backgroundMaintenance,
    performanceProfiling,
    workflowHealthMonitoring,
  ];
}

/// Feature Manager — persists and resolves feature flag states locally.
/// Flags default to their [FeatureFlag.defaultValue] if not explicitly set.
class FeatureManager {
  final PrefsManager _prefs;
  final Map<String, bool> _overrides = {};

  FeatureManager({PrefsManager? prefs}) : _prefs = prefs ?? PrefsManager();

  /// Initialize: load all persisted flag states into memory.
  Future<void> initialize() async {
    for (final flag in MudooFeatures.all) {
      final stored = _prefs.getBool(flag.key, defaultValue: flag.defaultValue);
      _overrides[flag.key] = stored;
    }
    Logger.info(
      'FeatureManager initialized — ${_overrides.length} flags loaded',
    );
  }

  /// Check whether a feature is currently enabled.
  bool isEnabled(FeatureFlag flag) {
    return _overrides[flag.key] ?? flag.defaultValue;
  }

  /// Enable or disable a feature flag and persist the change.
  Future<void> setEnabled(FeatureFlag flag, {required bool enabled}) async {
    _overrides[flag.key] = enabled;
    await _prefs.setBool(flag.key, enabled);
    Logger.info('FeatureManager: ${flag.key} → ${enabled ? "ON" : "OFF"}');
  }

  /// Reset a flag to its default value.
  Future<void> reset(FeatureFlag flag) async {
    _overrides[flag.key] = flag.defaultValue;
    await _prefs.setBool(flag.key, flag.defaultValue);
    Logger.debug('FeatureManager: ${flag.key} reset to ${flag.defaultValue}');
  }

  /// Reset all flags to defaults.
  Future<void> resetAll() async {
    for (final flag in MudooFeatures.all) {
      await reset(flag);
    }
    Logger.info('FeatureManager: all flags reset to defaults');
  }

  /// Full state snapshot for diagnostics.
  Map<String, bool> get snapshot => Map.unmodifiable(_overrides);
}

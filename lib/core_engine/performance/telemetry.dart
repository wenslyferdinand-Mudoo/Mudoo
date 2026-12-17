import '../storage/prefs_manager.dart';
import 'profiler.dart';
import '../../utils/logger.dart';

/// Local telemetry service — persists performance metrics and usage counters.
/// All data stays on-device. Designed for future Cascade AI plugin access.
class Telemetry {
  final PrefsManager _prefs;
  final Profiler profiler;

  static const _kSnapshotKey = 'telemetry_last_snapshot';
  static const _kSessionCountKey = 'telemetry_session_count';
  static const _kWorkflowInvocationsKey = 'telemetry_workflow_invocations';
  static const _kWorkflowFailuresKey = 'telemetry_workflow_failures';
  static const _kTotalListeningMsKey = 'telemetry_total_listening_ms';

  Telemetry({
    PrefsManager? prefs,
    Profiler? profiler,
  })  : _prefs = prefs ?? PrefsManager(),
        profiler = profiler ?? Profiler();

  // ── Counters ───────────────────────────────────────────────

  /// Increment the session counter.
  Future<void> recordSession() async {
    final current = _prefs.getInt(_kSessionCountKey) ?? 0;
    await _prefs.setInt(_kSessionCountKey, current + 1);
  }

  /// Increment the workflow invocation counter.
  Future<void> recordWorkflowInvocation(String workflowName) async {
    final key = '${_kWorkflowInvocationsKey}_$workflowName';
    final current = _prefs.getInt(key) ?? 0;
    await _prefs.setInt(key, current + 1);
  }

  /// Increment the workflow failure counter.
  Future<void> recordWorkflowFailure(String workflowName) async {
    final key = '${_kWorkflowFailuresKey}_$workflowName';
    final current = _prefs.getInt(key) ?? 0;
    await _prefs.setInt(key, current + 1);
  }

  /// Add to the cumulative listening time.
  Future<void> recordListeningTime(Duration duration) async {
    final current = _prefs.getInt(_kTotalListeningMsKey) ?? 0;
    await _prefs.setInt(_kTotalListeningMsKey, current + duration.inMilliseconds);
  }

  // ── Snapshot ───────────────────────────────────────────────

  /// Collect and persist a full telemetry snapshot.
  Future<Map<String, dynamic>> takeSnapshot() async {
    final snapshot = <String, dynamic>{
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'sessionCount': _prefs.getInt(_kSessionCountKey) ?? 0,
      'totalListeningMs': _prefs.getInt(_kTotalListeningMsKey) ?? 0,
      'profilerSummary': profiler.summary,
    };

    await _prefs.setString(_kSnapshotKey, snapshot.toString());
    Logger.info('Telemetry: snapshot taken at ${DateTime.now()}');
    return snapshot;
  }

  /// Retrieve the last persisted snapshot as a string.
  String? get lastSnapshotRaw => _prefs.getString(_kSnapshotKey);

  // ── Health indicators ──────────────────────────────────────

  /// Failure rate for a given workflow (0.0–1.0).
  double failureRateFor(String workflowName) {
    final invocations =
        _prefs.getInt('${_kWorkflowInvocationsKey}_$workflowName') ?? 0;
    final failures =
        _prefs.getInt('${_kWorkflowFailuresKey}_$workflowName') ?? 0;
    if (invocations == 0) return 0.0;
    return (failures / invocations).clamp(0.0, 1.0);
  }

  /// Full metric export map — can be passed to Cascade layer.
  Map<String, dynamic> export() {
    return {
      'sessionCount': _prefs.getInt(_kSessionCountKey) ?? 0,
      'totalListeningMs': _prefs.getInt(_kTotalListeningMsKey) ?? 0,
      'profilerSummary': profiler.summary,
      'exportedAt': DateTime.now().millisecondsSinceEpoch,
    };
  }
}

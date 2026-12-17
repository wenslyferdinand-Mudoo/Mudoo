import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../storage/prefs_manager.dart';
import '../../utils/logger.dart';

/// Incremental scan workflow — scans only new or changed files since the last
/// full scan. Avoids re-processing the entire library on every launch.
/// Priority: MEDIUM | Type: BACKGROUND
class IncrementalScanWorkflow extends Workflow {
  final PrefsManager _prefs;

  static const _kLastScanKey = 'incremental_scan_last_timestamp';

  IncrementalScanWorkflow({PrefsManager? prefs})
      : _prefs = prefs ?? PrefsManager();

  @override
  String get name => 'IncrementalScanWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.medium;

  @override
  WorkflowType get type => WorkflowType.background;

  @override
  List<String> get dependencies => const [];

  @override
  int get maxRetries => 2;

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    switch (event.type) {
      case EventTypes.incrementalScanRequested:
        await _runIncrementalScan(event);
        break;
      case EventTypes.appOpened:
        await _checkAndScanIfNeeded(event);
        break;
    }
  }

  Future<void> _runIncrementalScan(MudooEvent event) async {
    final since = _lastScanTimestamp;
    Logger.info(
      'IncrementalScanWorkflow: scanning files modified since '
      '${since?.toIso8601String() ?? "never"}',
    );

    // Retrieve hint from payload (path list from UI or system scanner)
    final changedPaths =
        (event.payload?['changedPaths'] as List<dynamic>?)?.cast<String>() ?? [];

    if (changedPaths.isEmpty) {
      Logger.debug('IncrementalScanWorkflow: no changed paths provided — skipping');
      return;
    }

    Logger.info('IncrementalScanWorkflow: processing ${changedPaths.length} changed file(s)');

    // Process each changed path (metadata extraction would hook in here)
    for (final path in changedPaths) {
      Logger.debug('IncrementalScanWorkflow: processing $path');
    }

    await _updateLastScanTimestamp();
    Logger.info('IncrementalScanWorkflow: completed — timestamp updated');
  }

  Future<void> _checkAndScanIfNeeded(MudooEvent event) async {
    final last = _lastScanTimestamp;
    if (last == null) return; // Never scanned — let full ScanWorkflow handle it

    final age = DateTime.now().difference(last);
    if (age.inHours >= 6) {
      Logger.info('IncrementalScanWorkflow: library age ${age.inHours}h — triggering check');
      await _updateLastScanTimestamp();
    }
  }

  DateTime? get _lastScanTimestamp {
    final ms = _prefs.getInt(_kLastScanKey);
    return ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }

  Future<void> _updateLastScanTimestamp() async {
    await _prefs.setInt(
      _kLastScanKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }
}

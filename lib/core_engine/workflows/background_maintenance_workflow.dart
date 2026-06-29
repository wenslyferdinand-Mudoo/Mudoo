import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../storage/prefs_manager.dart';
import '../../core/database/database_service.dart';
import '../../utils/logger.dart';

/// Background maintenance workflow — performs periodic housekeeping tasks:
/// - Pruning stale listening history records
/// - Rebuilding lightweight search indexes
/// - Clearing orphaned preference keys
/// 
/// Priority: LOW | Type: IDLE — only runs when device is idle.
class BackgroundMaintenanceWorkflow extends Workflow {
  final PrefsManager _prefs;
  final MudooDatabase _db;

  static const _kLastMaintenanceKey = 'maintenance_last_run';
  static const _kMaxHistoryRows = 500;

  BackgroundMaintenanceWorkflow({PrefsManager? prefs, MudooDatabase? db})
      : _prefs = prefs ?? PrefsManager(),
        _db = db ?? MudooDatabase();

  @override
  String get name => 'BackgroundMaintenanceWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.low;

  @override
  WorkflowType get type => WorkflowType.idle;

  @override
  List<String> get dependencies => const [];

  @override
  int get maxRetries => 1;

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    switch (event.type) {
      case EventTypes.backgroundMaintenanceRequested:
      case EventTypes.deviceIdle:
        await _runMaintenance();
        break;
    }
  }

  Future<void> _runMaintenance() async {
    final last = _lastMaintenanceRun;
    if (last != null && DateTime.now().difference(last).inHours < 24) {
      Logger.debug('BackgroundMaintenanceWorkflow: skipping — ran < 24h ago');
      return;
    }

    Logger.info('BackgroundMaintenanceWorkflow: starting maintenance cycle');
    final stopwatch = Stopwatch()..start();

    await _pruneListeningHistory();
    await _cleanOrphanedPrefs();

    stopwatch.stop();
    await _prefs.setInt(
      _kLastMaintenanceKey,
      DateTime.now().millisecondsSinceEpoch,
    );

    Logger.info(
      'BackgroundMaintenanceWorkflow: completed in ${stopwatch.elapsedMilliseconds}ms',
    );
  }

  Future<void> _pruneListeningHistory() async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        'listening_history',
        orderBy: 'played_at DESC',
        limit: _kMaxHistoryRows * 2,
      );

      if (rows.length > _kMaxHistoryRows) {
        final cutoff = rows[_kMaxHistoryRows - 1]['played_at'] as int? ?? 0;
        final deleted = await db.delete(
          'listening_history',
          where: 'played_at < ?',
          whereArgs: [cutoff],
        );
        Logger.debug('BackgroundMaintenanceWorkflow: pruned $deleted stale history rows');
      }
    } catch (e, st) {
      Logger.error('BackgroundMaintenanceWorkflow: history prune failed', error: e, stackTrace: st);
    }
  }

  Future<void> _cleanOrphanedPrefs() async {
    // Remove stale resume positions older than 7 days
    final keysToRemove = <String>[];
    final cutoff = DateTime.now()
        .subtract(const Duration(days: 7))
        .millisecondsSinceEpoch;

    final lastScan = _prefs.getInt('last_scan_timestamp') ?? 0;
    if (lastScan > 0 && lastScan < cutoff) {
      keysToRemove.add('last_scan_timestamp');
    }

    for (final key in keysToRemove) {
      await _prefs.remove(key);
      Logger.debug('BackgroundMaintenanceWorkflow: removed stale pref "$key"');
    }
  }

  DateTime? get _lastMaintenanceRun {
    final ms = _prefs.getInt(_kLastMaintenanceKey);
    return ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }
}

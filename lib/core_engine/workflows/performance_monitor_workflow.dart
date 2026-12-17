import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../performance/telemetry.dart';
import '../../utils/logger.dart';

/// Performance monitor workflow — collects and persists profiling snapshots.
/// Listens for PERFORMANCE_SNAPSHOT_REQUESTED and SESSION_ENDED events.
///
/// Priority: LOW | Type: BACKGROUND
class PerformanceMonitorWorkflow extends Workflow {
  final Telemetry _telemetry;

  PerformanceMonitorWorkflow({Telemetry? telemetry})
    : _telemetry = telemetry ?? Telemetry();

  @override
  String get name => 'PerformanceMonitorWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.low;

  @override
  WorkflowType get type => WorkflowType.background;

  @override
  int get maxRetries => 0;

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    switch (event.type) {
      case EventTypes.performanceSnapshotRequested:
        await _takeSnapshot(event);
        break;
      case EventTypes.sessionEnded:
        await _onSessionEnd(event);
        break;
      case EventTypes.workflowCompleted:
        _recordWorkflowCompletion(event);
        break;
      case EventTypes.workflowFailed:
        await _recordWorkflowFailure(event);
        break;
    }
  }

  Future<void> _takeSnapshot(MudooEvent event) async {
    final snapshot = await _telemetry.takeSnapshot();
    Logger.info(
      'PerformanceMonitorWorkflow: snapshot taken '
      '(${snapshot.length} keys)',
    );
  }

  Future<void> _onSessionEnd(MudooEvent event) async {
    final durationSeconds = event.payload?['durationSeconds'] as int? ?? 0;
    await _telemetry.recordListeningTime(Duration(seconds: durationSeconds));
    await _telemetry.recordSession();
    await _telemetry.takeSnapshot();
  }

  void _recordWorkflowCompletion(MudooEvent event) {
    final workflowName = event.payload?['workflowName'] as String? ?? 'unknown';
    final execMs = event.payload?['executionMs'] as int?;
    if (execMs != null) {
      Logger.debug(
        'PerformanceMonitorWorkflow: $workflowName completed in ${execMs}ms',
      );
    }
    _telemetry.profiler.stop(workflowName);
  }

  Future<void> _recordWorkflowFailure(MudooEvent event) async {
    final workflowName = event.payload?['workflowName'] as String? ?? 'unknown';
    await _telemetry.recordWorkflowFailure(workflowName);
  }
}

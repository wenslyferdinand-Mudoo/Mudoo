import '../events/event_bus.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../registry/workflow_registry.dart';
import '../../utils/logger.dart';

/// Health record for a single workflow.
class WorkflowHealthRecord {
  final String workflowName;
  int successCount;
  int failureCount;
  DateTime? lastSuccess;
  DateTime? lastFailure;
  Duration? lastExecutionTime;

  WorkflowHealthRecord(this.workflowName)
      : successCount = 0,
        failureCount = 0;

  /// Success rate 0.0–1.0.
  double get successRate {
    final total = successCount + failureCount;
    if (total == 0) return 1.0;
    return successCount / total;
  }

  /// Whether this workflow is considered unhealthy (>30% failure rate).
  bool get isUnhealthy => successRate < 0.70 && (successCount + failureCount) > 3;

  Map<String, dynamic> toMap() => {
    'workflowName': workflowName,
    'successCount': successCount,
    'failureCount': failureCount,
    'successRate': successRate,
    'isUnhealthy': isUnhealthy,
    'lastSuccess': lastSuccess?.millisecondsSinceEpoch,
    'lastFailure': lastFailure?.millisecondsSinceEpoch,
    'lastExecutionMs': lastExecutionTime?.inMilliseconds,
  };
}

/// Workflow Health Monitor — tracks success/failure rates across all workflows.
/// Emits WORKFLOW_HEALTH_CHECK events and alerts when workflows degrade.
class WorkflowHealthMonitor {
  final EventBus _eventBus;
  final WorkflowRegistry _registry;

  final Map<String, WorkflowHealthRecord> _records = {};
  bool _isMonitoring = false;

  WorkflowHealthMonitor({
    required EventBus eventBus,
    required WorkflowRegistry registry,
  })  : _eventBus = eventBus,
        _registry = registry;

  // ── Lifecycle ──────────────────────────────────────────────

  void start() {
    if (_isMonitoring) return;
    _isMonitoring = true;
    _listenForWorkflowEvents();
    Logger.info('WorkflowHealthMonitor started');
  }

  void stop() {
    _isMonitoring = false;
    Logger.info('WorkflowHealthMonitor stopped');
  }

  bool get isMonitoring => _isMonitoring;

  // ── Recording ──────────────────────────────────────────────

  /// Record a successful workflow execution.
  void recordSuccess(String workflowName, {Duration? executionTime}) {
    final record = _getOrCreate(workflowName);
    record.successCount++;
    record.lastSuccess = DateTime.now();
    record.lastExecutionTime = executionTime;

    _eventBus.emit(MudooEvent(
      type: EventTypes.workflowCompleted,
      payload: {'workflowName': workflowName, 'executionMs': executionTime?.inMilliseconds},
    ));
  }

  /// Record a workflow failure.
  void recordFailure(String workflowName, Object error) {
    final record = _getOrCreate(workflowName);
    record.failureCount++;
    record.lastFailure = DateTime.now();

    Logger.warning(
      'WorkflowHealthMonitor: $workflowName failed '
      '(rate=${((1 - record.successRate) * 100).toStringAsFixed(1)}%)',
    );

    _eventBus.emit(MudooEvent(
      type: EventTypes.workflowFailed,
      payload: {
        'workflowName': workflowName,
        'error': error.toString(),
        'failureCount': record.failureCount,
      },
    ));
  }

  // ── Health checks ──────────────────────────────────────────

  /// Run a full health check and emit a summary event.
  void runHealthCheck() {
    if (!_isMonitoring) return;

    final unhealthy = _records.values.where((r) => r.isUnhealthy).toList();
    final summary = {
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'totalWorkflows': _records.length,
      'unhealthyWorkflows': unhealthy.map((r) => r.workflowName).toList(),
      'records': _records.map((k, v) => MapEntry(k, v.toMap())),
    };

    _eventBus.emit(MudooEvent(
      type: EventTypes.workflowHealthCheck,
      payload: summary,
    ));

    if (unhealthy.isNotEmpty) {
      Logger.warning(
        'WorkflowHealthMonitor: ${unhealthy.length} unhealthy workflow(s): '
        '${unhealthy.map((r) => r.workflowName).join(', ')}',
      );
    } else {
      Logger.info('WorkflowHealthMonitor: all workflows healthy');
    }
  }

  /// Health record for a specific workflow.
  WorkflowHealthRecord? recordFor(String workflowName) => _records[workflowName];

  /// All health records.
  Map<String, WorkflowHealthRecord> get allRecords => Map.unmodifiable(_records);

  /// Registered event types tracked by the registry.
  List<String> get monitoredEventTypes => _registry.registeredEvents;

  // ── Private ────────────────────────────────────────────────

  WorkflowHealthRecord _getOrCreate(String name) {
    return _records.putIfAbsent(name, () => WorkflowHealthRecord(name));
  }

  void _listenForWorkflowEvents() {
    _eventBus.stream.listen(
      (event) {
        if (!_isMonitoring) return;
        if (event.type == EventTypes.workflowHealthCheck) {
          runHealthCheck();
        }
      },
      onError: (Object e, StackTrace st) {
        Logger.error('WorkflowHealthMonitor stream error', error: e, stackTrace: st);
      },
    );
  }
}

import '../workflows/workflow.dart';
import '../resources/resource_manager.dart';
import '../events/event.dart';

/// Deferred task entry — workflow + its triggering event, waiting for resources.
class _DeferredTask {
  final Workflow workflow;
  final MudooEvent event;
  final DateTime deferredAt;

  _DeferredTask(this.workflow, this.event) : deferredAt = DateTime.now();
}

/// Workflow scheduler - manages workflow execution with resource checks.
/// Defers tasks when resources are constrained instead of silently dropping them.
class WorkflowScheduler {
  final ResourceManager resourceManager;

  /// Max deferred tasks kept in queue (ring buffer behaviour).
  final int maxDeferredTasks;

  final List<Workflow> _runningWorkflows = [];
  final List<_DeferredTask> _deferredQueue = [];

  WorkflowScheduler({
    required this.resourceManager,
    this.maxDeferredTasks = 20,
  });

  /// Schedule a workflow for execution with the given event.
  /// If resources are constrained, the task is deferred instead of dropped.
  void schedule(Workflow workflow, MudooEvent event) {
    if (!workflow.canRun()) return;

    if (!resourceManager.allowHeavyTask()) {
      _defer(workflow, event);
      return;
    }

    _execute(workflow, event);
  }

  /// Attempt to flush any deferred tasks now that resources may have recovered.
  /// Call this when device state improves (battery charging, idle detected, etc.).
  void flushDeferred() {
    if (_deferredQueue.isEmpty) return;
    if (!resourceManager.allowHeavyTask()) return;

    final toRun = List<_DeferredTask>.from(_deferredQueue);
    _deferredQueue.clear();

    for (final task in toRun) {
      if (task.workflow.canRun()) {
        _execute(task.workflow, task.event);
      }
    }
  }

  void _defer(Workflow workflow, MudooEvent event) {
    if (_deferredQueue.length >= maxDeferredTasks) {
      _deferredQueue.removeAt(0);
    }
    _deferredQueue.add(_DeferredTask(workflow, event));
  }

  void _execute(Workflow workflow, MudooEvent event) {
    _runningWorkflows.add(workflow);
    workflow.execute(event).whenComplete(() {
      _runningWorkflows.remove(workflow);
    });
  }

  /// Pause (drop from queue) all deferred LOW-priority workflows.
  /// Called by the spec bridge when battery drops below 20%.
  void pauseLowPriority() {
    _deferredQueue.removeWhere(
      (task) => task.workflow.priority == WorkflowPriority.low,
    );
  }

  /// Check if there are any workflows currently running.
  bool get hasRunningWorkflows => _runningWorkflows.isNotEmpty;

  /// Get count of currently running workflows.
  int get runningCount => _runningWorkflows.length;

  /// Get count of deferred (waiting) workflows.
  int get deferredCount => _deferredQueue.length;

  /// Whether there are tasks waiting for resources.
  bool get hasDeferredTasks => _deferredQueue.isNotEmpty;
}

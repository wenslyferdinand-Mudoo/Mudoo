import '../workflows/workflow.dart';
import '../resources/resource_manager.dart';
import '../events/event.dart';

/// Scheduler for prioritizing and managing workflow execution.
class Scheduler {
  final ResourceManager _resourceManager;
  final List<Workflow> _queue = [];
  bool _isProcessing = false;

  Scheduler({ResourceManager? resourceManager})
    : _resourceManager = resourceManager ?? ResourceManager();

  /// Schedule a workflow for execution
  void schedule(Workflow workflow, MudooEvent event) {
    if (!workflow.canRun()) {
      return;
    }

    // Check resource availability
    if (!_resourceManager.allowHeavyTask() && _isHeavyWorkflow(workflow)) {
      // Queue for later execution
      _queue.add(workflow);
      return;
    }

    _execute(workflow, event);
  }

  /// Check if currently processing workflows
  bool get isProcessing => _isProcessing;

  /// Get queue size
  int get queueSize => _queue.length;

  bool _isHeavyWorkflow(Workflow workflow) {
    // Define heavy workflows that need resource check
    final heavyWorkflows = ['scan', 'ai_analysis', 'library_sync'];
    return heavyWorkflows.contains(workflow.name.toLowerCase());
  }

  Future<void> _execute(Workflow workflow, MudooEvent event) async {
    _isProcessing = true;
    try {
      await workflow.execute(event);
    } finally {
      _isProcessing = false;
      _processQueue();
    }
  }

  void _processQueue() {
    if (_queue.isEmpty || _isProcessing) return;

    if (_resourceManager.allowHeavyTask()) {
      final workflow = _queue.removeAt(0);
      _execute(workflow, MudooEvent(type: 'QUEUED_WORKFLOW', payload: {}));
    }
  }
}

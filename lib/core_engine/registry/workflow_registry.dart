import '../workflows/workflow.dart';

/// Workflow registry - plugin system for registering workflows to event types.
class WorkflowRegistry {
  final Map<String, List<Workflow>> _map = {};

  /// Register a workflow to respond to a specific event type.
  void register(String event, Workflow workflow) {
    _map.putIfAbsent(event, () => []).add(workflow);
  }

  /// Unregister a workflow from an event type.
  void unregister(String event, Workflow workflow) {
    final workflows = _map[event];
    if (workflows != null) {
      workflows.remove(workflow);
      if (workflows.isEmpty) {
        _map.remove(event);
      }
    }
  }

  /// Get all workflows registered for a specific event type.
  List<Workflow> getWorkflows(String event) {
    return _map[event] ?? [];
  }

  /// Get all registered event types.
  List<String> get registeredEvents => _map.keys.toList();

  /// Clear all registrations.
  void clear() {
    _map.clear();
  }
}

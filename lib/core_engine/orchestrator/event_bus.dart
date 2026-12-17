import '../events/event.dart';
import '../events/event_bus.dart';

/// Event bus wrapper for the orchestrator layer.
/// Provides typed event access and filtering capabilities.
class OrchestratorEventBus {
  final EventBus _eventBus;

  OrchestratorEventBus({EventBus? eventBus}) : _eventBus = eventBus ?? EventBus();

  /// Get the underlying event bus stream
  Stream<MudooEvent> get stream => _eventBus.stream;

  /// Emit an event
  void emit(MudooEvent event) => _eventBus.emit(event);

  /// Listen to specific event types
  Stream<MudooEvent> on(String eventType) => _eventBus.on(eventType);

  /// Dispose resources
  void dispose() => _eventBus.dispose();
}

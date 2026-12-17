import 'dart:async';
import 'event.dart';

/// Central event bus for the Mudoo workflow orchestrator.
/// Provides broadcast streaming of events to all registered workflows.
class EventBus {
  final _controller = StreamController<MudooEvent>.broadcast();

  /// Stream of all events emitted on the bus.
  Stream<MudooEvent> get stream => _controller.stream;

  /// Emit a new event to all listeners.
  void emit(MudooEvent event) {
    _controller.add(event);
  }

  /// Create a filtered stream for specific event types.
  Stream<MudooEvent> on(String eventType) {
    return _controller.stream.where((event) => event.type == eventType);
  }

  /// Dispose the event bus and close the stream controller.
  void dispose() {
    _controller.close();
  }
}

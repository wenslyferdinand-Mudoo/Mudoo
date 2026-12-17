/// Core event class for the Mudoo workflow orchestrator.
/// Every action in Mudoo becomes an event that workflows can respond to.
class MudooEvent {
  final String type;
  final Map<String, dynamic>? payload;
  final DateTime timestamp;

  MudooEvent({
    required this.type,
    this.payload,
  }) : timestamp = DateTime.now();

  @override
  String toString() => 'MudooEvent(type: $type, timestamp: $timestamp, payload: $payload)';
}

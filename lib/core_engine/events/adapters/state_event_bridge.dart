import '../event.dart';
import '../event_bus.dart';
import '../event_types.dart';
import '../../state_intelligence/state_model.dart';
import '../../../utils/logger.dart';

/// Bridges StateEngine state changes into the EventBus.
/// Connects the State Intelligence Layer to the Orchestrator.
///
/// Usage: call [notifyStateChanged] from StateDispatcher when state changes.
class StateEventBridge {
  final EventBus eventBus;
  bool _active = false;

  StateEventBridge({required this.eventBus});

  void activate() {
    _active = true;
    Logger.info('StateEventBridge activated');
  }

  void deactivate() {
    _active = false;
    Logger.info('StateEventBridge deactivated');
  }

  /// Emit a USER_STATE_CHANGED event when state intelligence detects a transition.
  void notifyStateChanged(UserState newState, double confidence) {
    if (!_active) return;

    eventBus.emit(MudooEvent(
      type: EventTypes.userStateChanged,
      payload: {
        'state': newState.name,
        'confidence': confidence,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    ));

    Logger.workflow(EventTypes.userStateChanged, '${newState.name} (${(confidence * 100).toStringAsFixed(1)}%)');
  }

  /// Emit a PREDICTION_READY event when predictor generates a new forecast.
  void notifyPredictionReady(UserState predictedState, {int? forHour}) {
    if (!_active) return;

    eventBus.emit(MudooEvent(
      type: EventTypes.predictionReady,
      payload: {
        'predictedState': predictedState.name,
        'forHour': forHour,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    ));
  }

  bool get isActive => _active;
}

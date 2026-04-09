import 'state_model.dart';
import 'state_rules.dart';
import '../events/event_bus.dart';
import '../events/event.dart';
import '../events/event_types.dart';

/// Dispatches state changes to the system, activating appropriate workflows.
/// Acts as the bridge between the State Intelligence Layer and the rest of the app.
class StateDispatcher {
  final EventBus eventBus;
  final StateRules _rules = StateRules();

  UserState? _currentState;

  StateDispatcher({required this.eventBus});

  /// Apply a new user state - triggers system-wide adaptations
  void apply(UserState state, {double confidence = 1.0}) {
    if (_currentState == state) {
      // State hasn't changed, skip reconfiguration
      return;
    }

    _currentState = state;

    // Get workflows for this state
    final workflows = _rules.workflowsFor(state);

    // Get resource priority
    final priority = _rules.resourcePriorityFor(state);

    // Get UI config
    final uiConfig = _rules.uiConfigFor(state);

    // Emit state change event with full configuration
    eventBus.emit(MudooEvent(
      type: EventTypes.userPreferenceDetected,
      payload: {
        'state': state.name,
        'confidence': confidence,
        'workflows': workflows,
        'resourcePriority': priority.name,
        'uiConfig': {
          'reduceAnimations': uiConfig.reduceAnimations,
          'dimmedBrightness': uiConfig.dimmedBrightness,
          'minimalVisualizations': uiConfig.minimalVisualizations,
          'showMinimalControls': uiConfig.showMinimalControls,
          'hideNotifications': uiConfig.hideNotifications,
          'largeControls': uiConfig.largeControls,
          'highContrast': uiConfig.highContrast,
          'gestureOptimized': uiConfig.gestureOptimized,
        },
      },
    ));

    // Emit specific state events for direct workflow triggers
    _emitStateSpecificEvent(state);
  }

  /// Get the currently active state
  UserState? get currentState => _currentState;

  /// Check if system is in a specific state
  bool isInState(UserState state) => _currentState == state;

  /// Emit state-specific events for direct workflow hooks
  void _emitStateSpecificEvent(UserState state) {
    final stateEventType = _getStateEventType(state);
    if (stateEventType != null) {
      eventBus.emit(MudooEvent(
        type: stateEventType,
        payload: {'state': state.name, 'timestamp': DateTime.now().toIso8601String()},
      ));
    }
  }

  String? _getStateEventType(UserState state) {
    // Map states to event types
    switch (state) {
      case UserState.workout:
        return 'WORKOUT_MODE_ENTERED';
      case UserState.nightMode:
        return 'NIGHT_MODE_ENTERED';
      case UserState.deepListening:
        return 'DEEP_LISTENING_ENTERED';
      case UserState.focusMode:
        return 'FOCUS_MODE_ENTERED';
      case UserState.idle:
        return 'IDLE_MODE_ENTERED';
      default:
        return null;
    }
  }

  /// Force refresh of current state configuration
  void refresh() {
    if (_currentState != null) {
      apply(_currentState!);
    }
  }
}

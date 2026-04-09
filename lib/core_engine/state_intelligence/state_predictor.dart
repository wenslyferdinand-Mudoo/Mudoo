import 'state_model.dart';
import 'state_memory.dart';

/// Predicts future user states based on historical patterns.
/// Uses simple pattern matching - will evolve to local ML model.
class StatePredictor {
  /// Predict next likely state based on recent history and time patterns
  UserState predict(StateMemory memory) {
    final recent = memory.recent(5);
    if (recent.isEmpty) {
      return UserState.idle;
    }

    // Check for stable state pattern
    final currentState = recent.last.state;
    final stableCount = _countConsecutive(recent, currentState);

    // If state is stable, predict continuation
    if (stableCount >= 3) {
      return currentState;
    }

    // Check for time-based patterns
    final hour = DateTime.now().hour;
    final timePattern = _predictFromTime(memory, hour);
    if (timePattern != null) {
      return timePattern;
    }

    // Check for transition patterns
    final transition = _predictTransition(recent);
    if (transition != null) {
      return transition;
    }

    // Default to most recent state
    return currentState;
  }

  /// Predict state for a specific future hour (for preloading)
  UserState? predictForHour(StateMemory memory, int hour) {
    // Find historical patterns at this hour
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day);
    final targetTime = dayStart.add(Duration(hours: hour));

    final historicalStates = memory.getRange(
      targetTime.subtract(const Duration(days: 7)),
      targetTime,
    );

    if (historicalStates.isEmpty) return null;

    // Count state frequency at this hour
    final stateCounts = <UserState, int>{};
    for (final snapshot in historicalStates) {
      if (snapshot.timestamp.hour == hour) {
        stateCounts[snapshot.state] = (stateCounts[snapshot.state] ?? 0) + 1;
      }
    }

    if (stateCounts.isEmpty) return null;

    // Return most common state at this hour
    return stateCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  /// Predict confidence score for a prediction
  double predictConfidence(StateMemory memory, UserState predictedState) {
    final recent = memory.recent(10);
    if (recent.isEmpty) return 0.3;

    // Check if prediction matches recent dominant state
    final dominant = memory.dominantRecentState;
    if (dominant == predictedState) {
      return 0.8;
    }

    // Check time-based confidence
    final hour = DateTime.now().hour;
    final hourPrediction = predictForHour(memory, hour);
    if (hourPrediction == predictedState) {
      return 0.7;
    }

    return 0.5;
  }

  int _countConsecutive(List<StateSnapshot> snapshots, UserState state) {
    int count = 0;
    for (int i = snapshots.length - 1; i >= 0; i--) {
      if (snapshots[i].state == state) {
        count++;
      } else {
        break;
      }
    }
    return count;
  }

  UserState? _predictFromTime(StateMemory memory, int hour) {
    // Time-based heuristics
    if (hour >= 22 || hour < 6) {
      return UserState.nightMode;
    }
    if (hour >= 6 && hour < 10) {
      return UserState.morningActive;
    }
    if ((hour >= 7 && hour <= 9) || (hour >= 17 && hour <= 19)) {
      return UserState.commuteMode;
    }

    // Check historical patterns
    final pattern = predictForHour(memory, hour);
    return pattern;
  }

  UserState? _predictTransition(List<StateSnapshot> recent) {
    if (recent.length < 3) return null;

    // Detect transition patterns
    final states = recent.map((s) => s.state).toList();

    // Workout often follows morning active
    if (states[states.length - 2] == UserState.morningActive &&
        states.last == UserState.casualListening) {
      return UserState.workout;
    }

    // Deep listening often follows focus mode
    if (states[states.length - 2] == UserState.focusMode &&
        states.last == UserState.deepListening) {
      return UserState.deepListening;
    }

    return null;
  }
}

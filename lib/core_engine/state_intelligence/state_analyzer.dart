import 'state_model.dart';

/// Analyzes listening statistics to determine the current user state.
/// Uses heuristic rules based on behavioral patterns.
class StateAnalyzer {
  /// Primary analysis method - determines user state from listening stats
  UserState analyze(ListeningStats stats) {
    // Check for workout mode (high BPM + activity)
    if (_isWorkoutMode(stats)) {
      return UserState.workout;
    }

    // Check for night mode
    if (_isNightMode(stats)) {
      return UserState.nightMode;
    }

    // Check for morning active
    if (_isMorningActive(stats)) {
      return UserState.morningActive;
    }

    // Check for focus mode (long session, low skip rate)
    if (_isFocusMode(stats)) {
      return UserState.focusMode;
    }

    // Check for deep listening
    if (_isDeepListening(stats)) {
      return UserState.deepListening;
    }

    // Check for favorite loop (high repeat rate)
    if (_isFavoriteLoop(stats)) {
      return UserState.favoriteLoop;
    }

    // Check for discovery mode (high variety)
    if (_isDiscoveryMode(stats)) {
      return UserState.discoveryMode;
    }

    // Check for commute mode
    if (_isCommuteMode(stats)) {
      return UserState.commuteMode;
    }

    // Default to casual listening
    return UserState.casualListening;
  }

  /// Calculate confidence score for the analysis
  double calculateConfidence(ListeningStats stats, UserState detectedState) {
    switch (detectedState) {
      case UserState.workout:
        return _workoutConfidence(stats);
      case UserState.nightMode:
        return _nightModeConfidence(stats);
      case UserState.deepListening:
        return _deepListeningConfidence(stats);
      case UserState.focusMode:
        return _focusModeConfidence(stats);
      default:
        return 0.6; // Default confidence for casual states
    }
  }

  // Private detection methods

  bool _isWorkoutMode(ListeningStats stats) {
    final highBpm = stats.bpmAverage != null && stats.bpmAverage! > 120;
    final highActivity =
        stats.accelerometerActivity != null &&
        stats.accelerometerActivity! > 0.5;

    return highBpm || (highActivity && stats.bluetoothDevice);
  }

  bool _isNightMode(ListeningStats stats) {
    return stats.hour >= 22 || stats.hour < 6;
  }

  bool _isMorningActive(ListeningStats stats) {
    return stats.hour >= 6 && stats.hour < 10;
  }

  bool _isDeepListening(ListeningStats stats) {
    return stats.sessionDuration > 45 &&
        stats.skipRate < 0.1 &&
        stats.uniqueSongsCount < 5;
  }

  bool _isFocusMode(ListeningStats stats) {
    return stats.sessionDuration > 30 &&
        stats.skipRate < 0.05 &&
        stats.headphonesConnected &&
        !stats.bluetoothDevice;
  }

  bool _isFavoriteLoop(ListeningStats stats) {
    final repeatRatio = stats.totalSongsCount > 0
        ? 1 - (stats.uniqueSongsCount / stats.totalSongsCount)
        : 0;
    return repeatRatio > 0.7;
  }

  bool _isDiscoveryMode(ListeningStats stats) {
    return stats.skipRate > 0.4 &&
        stats.uniqueSongsCount > stats.totalSongsCount * 0.8;
  }

  bool _isCommuteMode(ListeningStats stats) {
    final isCommuteHour =
        (stats.hour >= 7 && stats.hour <= 9) ||
        (stats.hour >= 17 && stats.hour <= 19);
    final weekday = stats.dayOfWeek >= 1 && stats.dayOfWeek <= 5;

    return isCommuteHour && weekday && stats.bluetoothDevice;
  }

  // Confidence calculation methods

  double _workoutConfidence(ListeningStats stats) {
    double confidence = 0.5;
    if (stats.bpmAverage != null && stats.bpmAverage! > 130) confidence += 0.2;
    if (stats.accelerometerActivity != null &&
        stats.accelerometerActivity! > 0.7) {
      confidence += 0.2;
    }
    if (stats.bluetoothDevice) confidence += 0.1;
    return confidence.clamp(0.0, 1.0);
  }

  double _nightModeConfidence(ListeningStats stats) {
    if (stats.hour >= 23 || stats.hour < 5) return 0.9;
    if (stats.hour >= 22 || stats.hour < 6) return 0.7;
    return 0.5;
  }

  double _deepListeningConfidence(ListeningStats stats) {
    double confidence = 0.5;
    if (stats.sessionDuration > 60) confidence += 0.2;
    if (stats.skipRate < 0.05) confidence += 0.2;
    if (stats.headphonesConnected) confidence += 0.1;
    return confidence;
  }

  double _focusModeConfidence(ListeningStats stats) {
    double confidence = 0.5;
    if (stats.skipRate < 0.02) confidence += 0.2;
    if (stats.sessionDuration > 45) confidence += 0.2;
    if (!stats.bluetoothDevice) confidence += 0.1;
    return confidence;
  }
}

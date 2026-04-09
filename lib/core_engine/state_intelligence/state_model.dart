/// Defines all possible user states that Mudoo can detect.
/// These states represent different listening contexts and user behaviors.
enum UserState {
  /// User is not actively listening, app in background
  idle,

  /// Light, casual listening - mixed content
  casualListening,

  /// Extended focused listening session
  deepListening,

  /// High BPM detected, likely physical activity
  workout,

  /// Late night listening, reduced UI activity
  nightMode,

  /// Exploring new music, high variety
  discoveryMode,

  /// Morning routine listening
  morningActive,

  /// Repetitive listening of favorites
  favoriteLoop,

  /// Commute or travel listening
  commuteMode,

  /// Focus/work session with music
  focusMode,
}

/// Represents a snapshot of the detected user state at a specific moment.
class StateSnapshot {
  final UserState state;
  final double confidence;
  final DateTime timestamp;

  StateSnapshot({
    required this.state,
    required this.confidence,
    required this.timestamp,
  });

  /// Convert to map for database storage
  Map<String, dynamic> toMap() {
    return {
      'state': state.name,
      'confidence': confidence,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  /// Create from database map
  factory StateSnapshot.fromMap(Map<String, dynamic> map) {
    return StateSnapshot(
      state: UserState.values.firstWhere(
        (e) => e.name == map['state'],
        orElse: () => UserState.idle,
      ),
      confidence: map['confidence'] as double,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
    );
  }

  @override
  String toString() => 'StateSnapshot(state: $state, confidence: ${(confidence * 100).toStringAsFixed(1)}%, at: $timestamp)';
}

/// Statistics about user's listening behavior for state analysis.
class ListeningStats {
  final DateTime timestamp;
  final int hour;
  final int dayOfWeek;
  final double? bpmAverage;
  final int sessionDuration;
  final bool isRepeatMode;
  final int uniqueSongsCount;
  final int totalSongsCount;
  final double skipRate;
  final bool headphonesConnected;
  final bool bluetoothDevice;
  final double? accelerometerActivity;

  ListeningStats({
    required this.timestamp,
    required this.hour,
    required this.dayOfWeek,
    this.bpmAverage,
    required this.sessionDuration,
    required this.isRepeatMode,
    required this.uniqueSongsCount,
    required this.totalSongsCount,
    required this.skipRate,
    required this.headphonesConnected,
    required this.bluetoothDevice,
    this.accelerometerActivity,
  });
}

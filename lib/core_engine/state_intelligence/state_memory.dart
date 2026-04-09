import 'state_model.dart';

/// Local memory for state learning - offline-first approach.
/// Stores state history and provides access patterns for prediction.
class StateMemory {
  final List<StateSnapshot> _history = [];
  final int _maxHistorySize;

  StateMemory({int maxHistorySize = 1000}) : _maxHistorySize = maxHistorySize;

  /// Add a new state snapshot to memory
  void add(StateSnapshot snapshot) {
    _history.add(snapshot);
    _trimIfNeeded();
  }

  /// Get recent N snapshots (most recent first)
  List<StateSnapshot> recent(int count) {
    final start = _history.length > count ? _history.length - count : 0;
    return _history.sublist(start).toList();
  }

  /// Get all history
  List<StateSnapshot> get all => List.unmodifiable(_history);

  /// Get history within a time range
  List<StateSnapshot> getRange(DateTime from, DateTime to) {
    return _history.where((s) => 
      s.timestamp.isAfter(from) && s.timestamp.isBefore(to)
    ).toList();
  }

  /// Calculate state frequency distribution
  Map<UserState, int> get stateDistribution {
    final distribution = <UserState, int>{};
    for (final snapshot in _history) {
      distribution[snapshot.state] = (distribution[snapshot.state] ?? 0) + 1;
    }
    return distribution;
  }

  /// Get most common state in recent history
  UserState? get dominantRecentState {
    final recent = this.recent(10);
    if (recent.isEmpty) return null;

    final counts = <UserState, int>{};
    for (final s in recent) {
      counts[s.state] = (counts[s.state] ?? 0) + 1;
    }

    return counts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  /// Get time since last occurrence of a specific state
  Duration? timeSince(UserState state) {
    for (int i = _history.length - 1; i >= 0; i--) {
      if (_history[i].state == state) {
        return DateTime.now().difference(_history[i].timestamp);
      }
    }
    return null;
  }

  /// Clear all history
  void clear() {
    _history.clear();
  }

  /// Get total count of stored snapshots
  int get count => _history.length;

  void _trimIfNeeded() {
    if (_history.length > _maxHistorySize) {
      _history.removeAt(0);
    }
  }
}

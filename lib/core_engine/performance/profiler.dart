import '../../utils/logger.dart';

/// A single profiled measurement.
class ProfileEntry {
  final String label;
  final Duration elapsed;
  final DateTime startedAt;

  ProfileEntry({
    required this.label,
    required this.elapsed,
    required this.startedAt,
  });

  Map<String, dynamic> toMap() => {
    'label': label,
    'elapsedMs': elapsed.inMilliseconds,
    'startedAt': startedAt.millisecondsSinceEpoch,
  };

  @override
  String toString() => '$label: ${elapsed.inMilliseconds}ms';
}

/// Local performance profiler — measures workflow and engine execution times.
/// Keeps an in-memory ring buffer of recent entries; no remote telemetry.
class Profiler {
  static const int _maxEntries = 100;

  final List<ProfileEntry> _entries = [];
  final Map<String, DateTime> _activeTimers = {};

  // ── Timer control ──────────────────────────────────────────

  /// Start a named timer.
  void start(String label) {
    _activeTimers[label] = DateTime.now();
  }

  /// Stop a named timer and record the measurement.
  ProfileEntry? stop(String label) {
    final started = _activeTimers.remove(label);
    if (started == null) {
      Logger.warning('Profiler: stop() called without matching start() for "$label"');
      return null;
    }
    final elapsed = DateTime.now().difference(started);
    return _record(label, elapsed, started);
  }

  /// Measure the execution time of [fn] under [label] automatically.
  Future<T> measure<T>(String label, Future<T> Function() fn) async {
    start(label);
    try {
      final result = await fn();
      stop(label);
      return result;
    } catch (e) {
      stop(label);
      rethrow;
    }
  }

  // ── Query ──────────────────────────────────────────────────

  /// All recorded entries, newest first.
  List<ProfileEntry> get entries => List.unmodifiable(_entries);

  /// Entries filtered by label prefix.
  List<ProfileEntry> entriesFor(String label) =>
      _entries.where((e) => e.label == label).toList();

  /// Average duration for a given label.
  Duration? averageFor(String label) {
    final matches = entriesFor(label);
    if (matches.isEmpty) return null;
    final totalMs = matches.fold<int>(0, (s, e) => s + e.elapsed.inMilliseconds);
    return Duration(milliseconds: totalMs ~/ matches.length);
  }

  /// Maximum recorded duration for a label.
  Duration? maxFor(String label) {
    final matches = entriesFor(label);
    if (matches.isEmpty) return null;
    return matches.map((e) => e.elapsed).reduce((a, b) => a > b ? a : b);
  }

  /// Summary map — useful for telemetry export.
  Map<String, dynamic> get summary {
    final labels = _entries.map((e) => e.label).toSet();
    return {
      for (final l in labels)
        l: {
          'count': entriesFor(l).length,
          'avgMs': averageFor(l)?.inMilliseconds,
          'maxMs': maxFor(l)?.inMilliseconds,
        }
    };
  }

  /// Clear all recorded entries.
  void clear() {
    _entries.clear();
    _activeTimers.clear();
  }

  // ── Private ────────────────────────────────────────────────

  ProfileEntry _record(String label, Duration elapsed, DateTime started) {
    final entry = ProfileEntry(
      label: label,
      elapsed: elapsed,
      startedAt: started,
    );
    _entries.insert(0, entry);
    if (_entries.length > _maxEntries) {
      _entries.removeLast();
    }
    Logger.debug('Profiler: $entry');
    return entry;
  }
}

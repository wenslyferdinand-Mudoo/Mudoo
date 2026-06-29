import '../storage/prefs_manager.dart';
import '../../utils/logger.dart';

/// Detected mood label.
enum DetectedMood {
  energetic,
  calm,
  happy,
  melancholic,
  focused,
  neutral,
}

/// A mood reading at a specific point in time.
class MoodReading {
  final DetectedMood mood;
  final double confidence;
  final DateTime timestamp;

  MoodReading({
    required this.mood,
    required this.confidence,
  }) : timestamp = DateTime.now();

  Map<String, dynamic> toMap() => {
    'mood': mood.name,
    'confidence': confidence,
    'timestamp': timestamp.millisecondsSinceEpoch,
  };
}

/// Heuristic Mood Engine — detects listening mood from real-time signals.
/// Uses skip rate, listening session length, BPM average, and time-of-day.
/// All computation is local — no cloud or ML model required at this stage.
class HeuristicMoodEngine {
  final PrefsManager _prefs;

  static const _kCurrentMoodKey = 'mood_engine_current';
  static const _kHistoryKey = 'mood_engine_history';
  static const _kMaxHistory = 30;

  DetectedMood _currentMood = DetectedMood.neutral;
  final List<MoodReading> _history = [];

  HeuristicMoodEngine({PrefsManager? prefs}) : _prefs = prefs ?? PrefsManager();

  /// Initialize from persisted last-known mood.
  Future<void> initialize() async {
    final raw = _prefs.getString(_kCurrentMoodKey);
    if (raw != null) {
      _currentMood = DetectedMood.values.firstWhere(
        (m) => m.name == raw,
        orElse: () => DetectedMood.neutral,
      );
    }
    Logger.info('HeuristicMoodEngine initialized — current mood: ${_currentMood.name}');
  }

  /// Detect mood from current session signals.
  /// [skipRate]         — ratio of songs skipped (0.0–1.0)
  /// [avgBpm]           — average BPM of recent tracks (nullable)
  /// [sessionMinutes]   — active listening time this session
  /// [hourOfDay]        — current hour (0–23) for time-of-day context
  Future<MoodReading> detect({
    required double skipRate,
    double? avgBpm,
    required int sessionMinutes,
    required int hourOfDay,
  }) async {
    final mood = _classify(skipRate, avgBpm, sessionMinutes, hourOfDay);
    final confidence = _computeConfidence(skipRate, sessionMinutes);

    final reading = MoodReading(mood: mood, confidence: confidence);
    _currentMood = mood;
    _history.insert(0, reading);
    if (_history.length > _kMaxHistory) {
      _history.removeLast();
    }

    await _prefs.setString(_kCurrentMoodKey, mood.name);
    await _persistHistory();

    Logger.info(
      'HeuristicMoodEngine: detected ${mood.name} (${(confidence * 100).toStringAsFixed(1)}%)',
    );
    return reading;
  }

  /// Current detected mood.
  DetectedMood get currentMood => _currentMood;

  /// Recent mood history (newest first).
  List<MoodReading> get history => List.unmodifiable(_history);

  /// Dominant mood over recent readings.
  DetectedMood get dominantMood {
    if (_history.isEmpty) return _currentMood;
    final freq = <DetectedMood, int>{};
    for (final r in _history) {
      freq[r.mood] = (freq[r.mood] ?? 0) + 1;
    }
    return freq.entries
        .reduce((a, b) => a.value >= b.value ? a : b)
        .key;
  }

  // ── Private ───────────────────────────────────────────────

  DetectedMood _classify(
    double skipRate,
    double? avgBpm,
    int sessionMinutes,
    int hourOfDay,
  ) {
    if (skipRate > 0.6) return DetectedMood.neutral;
    if (avgBpm != null && avgBpm > 140) return DetectedMood.energetic;
    if (avgBpm != null && avgBpm < 80) return DetectedMood.calm;
    if (sessionMinutes > 60 && skipRate < 0.2) return DetectedMood.focused;
    if (hourOfDay >= 22 || hourOfDay < 6) return DetectedMood.melancholic;
    if (hourOfDay >= 7 && hourOfDay < 12 && skipRate < 0.3) return DetectedMood.happy;
    return DetectedMood.neutral;
  }

  double _computeConfidence(double skipRate, int sessionMinutes) {
    final skipScore = 1.0 - skipRate;
    final sessionScore = (sessionMinutes / 60).clamp(0.0, 1.0);
    return ((skipScore * 0.6 + sessionScore * 0.4)).clamp(0.2, 0.95);
  }

  Future<void> _persistHistory() async {
    final raw = _history.take(10).map((r) => r.mood.name).toList();
    await _prefs.setStringList(_kHistoryKey, raw);
  }
}

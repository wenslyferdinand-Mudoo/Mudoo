import '../storage/prefs_manager.dart';
import '../state_intelligence/state_model.dart';
import '../../utils/logger.dart';

/// Content prediction result for a listening session.
class PredictionResult {
  final List<String> recommendedSongIds;
  final String predictedMood;
  final UserState predictedState;
  final double confidence;
  final DateTime generatedAt;

  PredictionResult({
    required this.recommendedSongIds,
    required this.predictedMood,
    required this.predictedState,
    required this.confidence,
  }) : generatedAt = DateTime.now();

  Map<String, dynamic> toMap() => {
    'recommendedSongIds': recommendedSongIds,
    'predictedMood': predictedMood,
    'predictedState': predictedState.name,
    'confidence': confidence,
    'generatedAt': generatedAt.millisecondsSinceEpoch,
  };
}

/// Heuristic Prediction Engine — content-level intelligence for Mudoo.
/// Distinct from StatePredictor (user-state prediction); this engine
/// predicts what songs/moods the user will want next based on history.
/// 100% local, no cloud calls.
class HeuristicPredictionEngine {
  final PrefsManager _prefs;

  static const _kHistoryKey = 'prediction_history';
  static const _kLastResultKey = 'prediction_last_result';
  static const _kMaxHistory = 50;

  PredictionResult? _lastResult;

  HeuristicPredictionEngine({PrefsManager? prefs}) : _prefs = prefs ?? PrefsManager();

  /// Initialize and load last known result from cache.
  Future<void> initialize() async {
    final raw = _prefs.getString(_kLastResultKey);
    if (raw != null) {
      Logger.debug('HeuristicPredictionEngine: loaded cached prediction');
    }
    Logger.info('HeuristicPredictionEngine initialized');
  }

  /// Generate next-session prediction based on listening history and state.
  /// Uses frequency analysis and time-of-day patterns.
  Future<PredictionResult> predict({
    required List<String> recentSongIds,
    required UserState currentState,
    required int hourOfDay,
  }) async {
    final mood = _inferMoodFromState(currentState, hourOfDay);
    final confidence = _computeConfidence(recentSongIds, currentState);
    final recommendations = _rankByFrequency(recentSongIds);

    final result = PredictionResult(
      recommendedSongIds: recommendations,
      predictedMood: mood,
      predictedState: currentState,
      confidence: confidence,
    );

    _lastResult = result;
    await _cacheResult(result);

    Logger.info(
      'HeuristicPredictionEngine: predicted mood=$mood, confidence=${(confidence * 100).toStringAsFixed(1)}%',
    );
    return result;
  }

  /// Return last computed prediction without recomputing.
  PredictionResult? get lastResult => _lastResult;

  /// Record a song play to refine future predictions.
  Future<void> recordPlay(String songId) async {
    final history = _prefs.getStringList(_kHistoryKey) ?? [];
    history.insert(0, songId);
    if (history.length > _kMaxHistory) {
      history.removeLast();
    }
    await _prefs.setStringList(_kHistoryKey, history);
  }

  // ── Private helpers ────────────────────────────────────────

  String _inferMoodFromState(UserState state, int hour) {
    switch (state) {
      case UserState.workout:
        return 'energetic';
      case UserState.focusMode:
        return 'focus';
      case UserState.nightMode:
        return 'calm';
      case UserState.morningActive:
        return 'upbeat';
      case UserState.deepListening:
        return 'immersive';
      case UserState.casualListening:
        return hour < 12 ? 'morning' : hour < 18 ? 'afternoon' : 'evening';
      default:
        return 'neutral';
    }
  }

  double _computeConfidence(List<String> songs, UserState state) {
    if (songs.isEmpty) return 0.1;
    final base = (songs.length / _kMaxHistory).clamp(0.0, 1.0);
    return (base * 0.7 + 0.3).clamp(0.0, 1.0);
  }

  List<String> _rankByFrequency(List<String> songs) {
    final freq = <String, int>{};
    for (final id in songs) {
      freq[id] = (freq[id] ?? 0) + 1;
    }
    final sorted = freq.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(20).map((e) => e.key).toList();
  }

  Future<void> _cacheResult(PredictionResult result) async {
    await _prefs.setString(
      _kLastResultKey,
      result.toMap().toString(),
    );
  }
}

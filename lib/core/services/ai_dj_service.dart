// cspell:disable
import 'dart:math';
import 'dart:async';
import '../database/database_service.dart';
import '../services/recommendation_engine.dart';

/// =====================================================
/// AI DJ SERVICE
/// Offline intelligent queue generation
/// Uses heuristics and local data for seamless transitions
/// =====================================================

/// Transition types
enum TransitionType {
  crossfade,
  beatMatch,
  keyMatch,
  moodShift,
  energyRamp,
  randomSurprise,
}

/// Track energy level
enum EnergyLevel { calm, relaxed, moderate, energetic, intense }

/// DJ Queue Item
class DJQueueItem {
  final String trackId;
  final String title;
  final String artist;
  final int durationMs;
  final EnergyLevel energyLevel;
  final String? genre;
  final TransitionType? suggestedTransition;
  final String? transitionReason;

  DJQueueItem({
    required this.trackId,
    required this.title,
    required this.artist,
    required this.durationMs,
    required this.energyLevel,
    this.genre,
    this.suggestedTransition,
    this.transitionReason,
  });
}

/// AI DJ Service - Local heuristic-based DJ
class AIDJService {
  static final AIDJService _instance = AIDJService._internal();
  factory AIDJService() => _instance;
  AIDJService._internal();

  final MudooDatabase _database = MudooDatabase.instance;
  final RecommendationEngine _recommendationEngine = RecommendationEngine();
  final Random _random = Random();

  // Current queue
  List<DJQueueItem> _currentQueue = [];
  int _currentIndex = -1;
  bool _isActive = false;
  EnergyLevel _currentEnergy = EnergyLevel.moderate;
  final _queueController = StreamController<List<DJQueueItem>>.broadcast();

  /// Stream of queue updates
  Stream<List<DJQueueItem>> get queueStream => _queueController.stream;

  /// Is AI DJ active
  bool get isActive => _isActive;

  /// Current queue
  List<DJQueueItem> get currentQueue => List.unmodifiable(_currentQueue);

  /// Current energy level
  EnergyLevel get currentEnergy => _currentEnergy;

  /// =====================================================
  /// DJ MODE CONTROL
  /// =====================================================

  void startDJMode() {
    _isActive = true;
  }

  void stopDJMode() {
    _isActive = false;
  }

  /// Generate a new DJ queue
  Future<void> generateQueue({
    String? seedTrackId,
    int length = 20,
    String? mood,
    EnergyLevel? targetEnergy,
  }) async {
    List<String> trackIds;

    if (seedTrackId != null) {
      // Generate queue based on seed track
      trackIds = await _generateQueueFromSeed(seedTrackId, length);
    } else if (mood != null) {
      // Generate mood-based queue
      trackIds = await _generateMoodQueue(mood, length);
    } else if (targetEnergy != null) {
      // Generate energy-based queue
      trackIds = await _generateEnergyQueue(targetEnergy, length);
    } else {
      // Generate discovery mix
      trackIds = await _generateDiscoveryQueue(length);
    }

    // Build DJ queue items with transitions
    _currentQueue = await _buildQueueWithTransitions(trackIds);
    _currentIndex = 0;
    _queueController.add(_currentQueue);
  }

  /// Move to next track in queue
  DJQueueItem? nextTrack() {
    if (_currentQueue.isEmpty) return null;

    _currentIndex++;
    if (_currentIndex >= _currentQueue.length) {
      // Auto-extend queue when reaching end
      _extendQueue();
      return _currentQueue[_currentIndex];
    }

    // Update energy level
    if (_currentIndex < _currentQueue.length) {
      _currentEnergy = _currentQueue[_currentIndex].energyLevel;
    }

    return _currentQueue[_currentIndex];
  }

  /// Get current track
  DJQueueItem? get currentTrack {
    if (_currentIndex >= 0 && _currentIndex < _currentQueue.length) {
      return _currentQueue[_currentIndex];
    }
    return null;
  }

  /// =====================================================
  /// QUEUE GENERATION ALGORITHMS
  /// =====================================================

  Future<List<String>> _generateQueueFromSeed(String seedId, int length) async {
    final queue = <String>[seedId];

    // Get similar tracks
    final similar = await _recommendationEngine.getSimilarTracks(
      seedId,
      limit: length * 2,
    );

    // Filter and select with variety
    final selected = _selectWithVariety(similar, length - 1);
    queue.addAll(selected);

    return queue;
  }

  Future<List<String>> _generateMoodQueue(String mood, int length) async {
    final db = await _database.database;

    // Map moods to genres and energy levels
    final moodConfig = _getMoodConfig(mood);

    // Query tracks matching mood
    final placeholders = List.filled(moodConfig.genres.length, '?').join(',');
    final tracks = await db.rawQuery(
      '''
      SELECT id FROM tracks
      WHERE genre IN ($placeholders)
        AND (play_count < 10 OR play_count IS NULL)
      ORDER BY RANDOM()
      LIMIT ?
    ''',
      [...moodConfig.genres, length * 2],
    );

    final trackIds = tracks.map((t) => t['id'] as String).toList();
    return _selectWithVariety(trackIds, length);
  }

  Future<List<String>> _generateEnergyQueue(
    EnergyLevel energy,
    int length,
  ) async {
    final db = await _database.database;

    // Energy level to BPM range mapping (unused for now - future BPM filtering)
    final _ = _energyToBpmRange(energy);

    // Query tracks in BPM range or by play patterns
    final tracks = await db.rawQuery(
      '''
      SELECT t.id FROM tracks t
      LEFT JOIN listening_history lh ON t.id = lh.track_id
      WHERE t.play_count < 10 OR t.play_count IS NULL
      GROUP BY t.id
      ORDER BY RANDOM()
      LIMIT ?
    ''',
      [length * 2],
    );

    final trackIds = tracks.map((t) => t['id'] as String).toList();
    return _selectWithVariety(trackIds, length);
  }

  Future<List<String>> _generateDiscoveryQueue(int length) async {
    // Use recommendation engine for discovery mix
    return await _recommendationEngine.getDiscoverWeekly(limit: length);
  }

  /// =====================================================
  /// TRANSITION ENGINE
  /// =====================================================

  Future<List<DJQueueItem>> _buildQueueWithTransitions(
    List<String> trackIds,
  ) async {
    final queue = <DJQueueItem>[];
    DJQueueItem? previous;

    for (final trackId in trackIds) {
      final track = await _database.getTrack(trackId);
      if (track == null) continue;

      final energy = _estimateEnergyLevel(track);
      final genre = track['genre'] as String?;

      TransitionType? transition;
      String? reason;

      if (previous != null) {
        // Determine best transition
        final transitionAnalysis = _analyzeTransition(
          previous,
          track,
          energy,
          genre,
        );
        transition = transitionAnalysis.type;
        reason = transitionAnalysis.reason;
      }

      final item = DJQueueItem(
        trackId: trackId,
        title: track['title'] as String? ?? 'Unknown',
        artist: track['artist'] as String? ?? 'Unknown Artist',
        durationMs: track['duration_ms'] as int? ?? 0,
        energyLevel: energy,
        genre: genre,
        suggestedTransition: transition,
        transitionReason: reason,
      );

      queue.add(item);
      previous = item;
    }

    return queue;
  }

  TransitionAnalysis _analyzeTransition(
    DJQueueItem previous,
    Map<String, dynamic> currentTrack,
    EnergyLevel currentEnergy,
    String? currentGenre,
  ) {
    // Same genre - smooth transition
    if (previous.genre != null && previous.genre == currentGenre) {
      return TransitionAnalysis(
        type: TransitionType.crossfade,
        reason: 'Same genre: ${previous.genre}',
      );
    }

    // Energy ramp up
    final energyDiff = currentEnergy.index - previous.energyLevel.index;
    if (energyDiff > 1) {
      return TransitionAnalysis(
        type: TransitionType.energyRamp,
        reason:
            'Energy ramp from ${previous.energyLevel.name} to ${currentEnergy.name}',
      );
    }

    // Energy drop - use mood shift
    if (energyDiff < -1) {
      return TransitionAnalysis(
        type: TransitionType.moodShift,
        reason: 'Energy transition to ${currentEnergy.name}',
      );
    }

    // Similar energy - beat match if possible
    if (energyDiff == 0) {
      return TransitionAnalysis(
        type: TransitionType.beatMatch,
        reason: 'Energy match at ${currentEnergy.name}',
      );
    }

    // Default
    return TransitionAnalysis(
      type: TransitionType.crossfade,
      reason: 'Smooth transition',
    );
  }

  /// =====================================================
  /// UTILITY METHODS
  /// =====================================================

  List<String> _selectWithVariety(List<String> candidates, int count) {
    if (candidates.length <= count) return candidates;

    final selected = <String>[];

    // First pass: select diverse tracks
    for (final trackId in candidates) {
      if (selected.length >= count) break;

      // Check artist diversity (simplified - would need to fetch track details)
      if (_random.nextDouble() > 0.3 || selected.length < count ~/ 2) {
        selected.add(trackId);
      }
    }

    // Fill remaining slots randomly
    while (selected.length < count && selected.length < candidates.length) {
      final remaining = candidates
          .where((id) => !selected.contains(id))
          .toList();
      if (remaining.isEmpty) break;
      selected.add(remaining[_random.nextInt(remaining.length)]);
    }

    return selected;
  }

  Future<void> _extendQueue() async {
    // Generate 10 more tracks based on current queue vibe
    final currentTrack = this.currentTrack;
    if (currentTrack == null) return;

    final newTracks = await _generateQueueFromSeed(currentTrack.trackId, 10);
    final newItems = await _buildQueueWithTransitions(newTracks);

    _currentQueue.addAll(newItems);
    _queueController.add(_currentQueue);
  }

  EnergyLevel _estimateEnergyLevel(Map<String, dynamic> track) {
    // Heuristic based on genre and play patterns
    final genre = (track['genre'] as String?)?.toLowerCase() ?? '';
    final playCount = track['play_count'] as int? ?? 0;

    // Genre-based estimation
    if (genre.contains('metal') ||
        genre.contains('dubstep') ||
        genre.contains('hardcore')) {
      return EnergyLevel.intense;
    }

    if (genre.contains('rock') ||
        genre.contains('electronic') ||
        genre.contains('pop')) {
      return EnergyLevel.energetic;
    }

    if (genre.contains('jazz') ||
        genre.contains('r&b') ||
        genre.contains('soul')) {
      return EnergyLevel.relaxed;
    }

    if (genre.contains('ambient') ||
        genre.contains('classical') ||
        genre.contains('meditation')) {
      return EnergyLevel.calm;
    }

    // Default based on play patterns
    if (playCount > 20) return EnergyLevel.energetic;
    if (playCount > 10) return EnergyLevel.moderate;

    return EnergyLevel.moderate;
  }

  MoodConfig _getMoodConfig(String mood) {
    switch (mood.toLowerCase()) {
      case 'chill':
      case 'relax':
        return MoodConfig(
          genres: ['ambient', 'jazz', 'acoustic', 'lo-fi'],
          targetEnergy: EnergyLevel.calm,
        );
      case 'focus':
      case 'work':
        return MoodConfig(
          genres: ['classical', 'ambient', 'instrumental', 'lo-fi'],
          targetEnergy: EnergyLevel.relaxed,
        );
      case 'party':
      case 'energy':
        return MoodConfig(
          genres: ['pop', 'electronic', 'dance', 'hip hop'],
          targetEnergy: EnergyLevel.energetic,
        );
      case 'workout':
        return MoodConfig(
          genres: ['rock', 'electronic', 'metal', 'hip hop'],
          targetEnergy: EnergyLevel.intense,
        );
      default:
        return MoodConfig(
          genres: ['pop', 'rock', 'electronic'],
          targetEnergy: EnergyLevel.moderate,
        );
    }
  }

  (int, int) _energyToBpmRange(EnergyLevel energy) {
    switch (energy) {
      case EnergyLevel.calm:
        return (60, 80);
      case EnergyLevel.relaxed:
        return (80, 100);
      case EnergyLevel.moderate:
        return (100, 120);
      case EnergyLevel.energetic:
        return (120, 140);
      case EnergyLevel.intense:
        return (140, 180);
    }
  }

  void dispose() {
    _queueController.close();
  }
}

/// Transition analysis result
class TransitionAnalysis {
  final TransitionType type;
  final String reason;

  TransitionAnalysis({required this.type, required this.reason});
}

/// Mood configuration
class MoodConfig {
  final List<String> genres;
  final EnergyLevel targetEnergy;

  MoodConfig({required this.genres, required this.targetEnergy});
}

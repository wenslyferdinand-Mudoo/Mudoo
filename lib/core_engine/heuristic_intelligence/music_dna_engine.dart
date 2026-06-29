import 'package:flutter/foundation.dart';
import '../storage/prefs_manager.dart';
import '../../utils/logger.dart';

/// Represents the musical DNA profile of a single track.
/// Stores acoustic characteristics used for similarity matching and mood tagging.
class MusicDna {
  final String songId;
  final double energy;        // 0.0 – 1.0
  final double valence;       // 0.0 – 1.0 (positive/negative mood)
  final double tempo;         // BPM-derived normalised 0.0 – 1.0
  final double bpm;           // Absolute BPM
  final double acousticness;  // 0.0 – 1.0
  final double danceability;  // 0.0 – 1.0
  final String? musicalKey;   // e.g., "C Maj", "A Min"
  final String? moodLabel;    // e.g., "Happy", "Dark", "Chill"
  final String? genreLabel;   // e.g., "Electronic", "Rock"
  final DateTime analysedAt;

  MusicDna({
    required this.songId,
    required this.energy,
    required this.valence,
    required this.tempo,
    required this.bpm,
    required this.acousticness,
    required this.danceability,
    this.musicalKey,
    this.moodLabel,
    this.genreLabel,
  }) : analysedAt = DateTime.now();

  /// Euclidean distance to another DNA (lower = more similar).
  double distanceTo(MusicDna other) {
    final dE = energy - other.energy;
    final dV = valence - other.valence;
    final dT = tempo - other.tempo;
    final dA = acousticness - other.acousticness;
    final dD = danceability - other.danceability;
    return (dE * dE + dV * dV + dT * dT + dA * dA + dD * dD);
  }

  Map<String, dynamic> toMap() => {
    'songId': songId,
    'energy': energy,
    'valence': valence,
    'tempo': tempo,
    'bpm': bpm,
    'acousticness': acousticness,
    'danceability': danceability,
    'musicalKey': musicalKey,
    'moodLabel': moodLabel,
    'genreLabel': genreLabel,
    'analysedAt': analysedAt.millisecondsSinceEpoch,
  };

  factory MusicDna.fromMap(Map<String, dynamic> m) => MusicDna(
    songId: m['songId'] as String,
    energy: (m['energy'] as num).toDouble(),
    valence: (m['valence'] as num).toDouble(),
    tempo: (m['tempo'] as num).toDouble(),
    bpm: (m['bpm'] as num? ?? 120.0).toDouble(),
    acousticness: (m['acousticness'] as num).toDouble(),
    danceability: (m['danceability'] as num).toDouble(),
    musicalKey: m['musicalKey'] as String?,
    moodLabel: m['moodLabel'] as String?,
    genreLabel: m['genreLabel'] as String?,
  );
}

/// Heuristic Music DNA Engine — builds acoustic profiles for tracks using
/// file metadata and improved heuristics.
/// All analysis runs in background isolates (Priority 4).
class HeuristicMusicDnaEngine {
  final PrefsManager _prefs;

  static const _kProfileCountKey = 'dna_profile_count';
  final Map<String, MusicDna> _cache = {};

  HeuristicMusicDnaEngine({PrefsManager? prefs}) : _prefs = prefs ?? PrefsManager();

  /// Initialize and report profile count.
  Future<void> initialize() async {
    final count = _prefs.getInt(_kProfileCountKey) ?? 0;
    Logger.info('HeuristicMusicDnaEngine initialized — $count profiles cached');
  }

  /// Analyse a track and build its DNA profile.
  /// Refined heuristics for energy, mood, and genre based on tempo and metadata.
  /// Runs in a background isolate for Priority 4 optimization.
  Future<MusicDna> analyse({
    required String songId,
    required int durationSeconds,
    double? bpm,
    String? genre,
    bool isAcoustic = false,
  }) async {
    final params = {
      'songId': songId,
      'durationSeconds': durationSeconds,
      'bpm': bpm,
      'genre': genre,
      'isAcoustic': isAcoustic,
    };

    final dnaMap = await compute(_analyseIsolate, params);
    final dna = MusicDna.fromMap(dnaMap);

    _cache[songId] = dna;
    await _persistCount();
    Logger.debug('HeuristicMusicDnaEngine: analysed $songId (BPM=${dna.bpm.toStringAsFixed(0)}, Mood=${dna.moodLabel})');
    return dna;
  }

  static Map<String, dynamic> _analyseIsolate(Map<String, dynamic> params) {
    final songId = params['songId'] as String;
    final durationSeconds = params['durationSeconds'] as int;
    final bpm = params['bpm'] as double?;
    final genre = params['genre'] as String?;
    final isAcoustic = params['isAcoustic'] as bool;

    // Use default values as we can't access instance methods easily in static compute
    final double actualBpm = bpm ?? (durationSeconds < 180 ? 128.0 : (durationSeconds < 240 ? 110.0 : 95.0));
    final normTempo = ((actualBpm - 60) / 140).clamp(0.0, 1.0);

    // Heuristic energy estimation
    double energyBase = normTempo * 0.7;
    if (genre != null) {
      final g = genre.toLowerCase();
      if (g.contains('rock') || g.contains('metal') || g.contains('dance') || g.contains('techno')) {
        energyBase += 0.3;
      } else if (g.contains('classical') || g.contains('ambient') || g.contains('jazz')) {
        energyBase -= 0.2;
      }
    }
    if (isAcoustic) {
      energyBase *= 0.6;
    }
    final energy = energyBase.clamp(0.1, 1.0);

    // Heuristic valence estimation
    double v = (energy * 0.5 + normTempo * 0.5);
    if (genre?.toLowerCase().contains('blues') ?? false) {
      v -= 0.3;
    }
    final valence = v.clamp(0.1, 0.9);

    // Label mood
    String mood;
    if (energy > 0.7 && valence > 0.7) {
      mood = 'Energetic & Happy';
    } else if (energy > 0.7 && valence < 0.4) {
      mood = 'Aggressive/Dark';
    } else if (energy < 0.4 && valence > 0.7) {
      mood = 'Chill & Happy';
    } else if (energy < 0.4 && valence < 0.4) {
      mood = 'Melancholic';
    } else if (energy > 0.6) {
      mood = 'Energetic';
    } else if (energy < 0.4) {
      mood = 'Relaxed';
    } else {
      mood = 'Neutral';
    }

    final dna = MusicDna(
      songId: songId,
      energy: energy,
      valence: valence,
      tempo: normTempo,
      bpm: actualBpm,
      acousticness: isAcoustic ? 0.8 : 0.2,
      danceability: (normTempo * 0.6 + energy * 0.4).clamp(0.0, 1.0),
      moodLabel: mood,
      genreLabel: genre,
    );

    return dna.toMap();
  }

  /// Find the N most similar songs to [targetId] from the local cache.
  List<String> findSimilar(String targetId, {int topN = 10}) {
    final target = _cache[targetId];
    if (target == null) return [];

    final others = _cache.entries
        .where((e) => e.key != targetId)
        .map((e) => MapEntry(e.key, target.distanceTo(e.value)))
        .toList()
      ..sort((a, b) => a.value.compareTo(b.value));

    return others.take(topN).map((e) => e.key).toList();
  }

  /// Get DNA profile for a song, or null if not yet analysed.
  MusicDna? profileFor(String songId) => _cache[songId];

  /// Total number of analysed profiles.
  int get profileCount => _cache.length;

  Future<void> _persistCount() async {
    await _prefs.setInt(_kProfileCountKey, _cache.length);
  }
}

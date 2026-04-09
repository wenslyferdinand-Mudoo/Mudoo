import '../storage/prefs_manager.dart';
import '../../utils/logger.dart';

/// Represents the musical DNA profile of a single track.
/// Stores acoustic characteristics used for similarity matching and mood tagging.
class MusicDna {
  final String songId;
  final double energy;        // 0.0 – 1.0
  final double valence;       // 0.0 – 1.0 (positive/negative mood)
  final double tempo;         // BPM-derived normalised 0.0 – 1.0
  final double acousticness;  // 0.0 – 1.0
  final double danceability;  // 0.0 – 1.0
  final DateTime analysedAt;

  MusicDna({
    required this.songId,
    required this.energy,
    required this.valence,
    required this.tempo,
    required this.acousticness,
    required this.danceability,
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
    'acousticness': acousticness,
    'danceability': danceability,
    'analysedAt': analysedAt.millisecondsSinceEpoch,
  };

  factory MusicDna.fromMap(Map<String, dynamic> m) => MusicDna(
    songId: m['songId'] as String,
    energy: (m['energy'] as num).toDouble(),
    valence: (m['valence'] as num).toDouble(),
    tempo: (m['tempo'] as num).toDouble(),
    acousticness: (m['acousticness'] as num).toDouble(),
    danceability: (m['danceability'] as num).toDouble(),
  );
}

/// Music DNA Engine — builds acoustic profiles for tracks using
/// file metadata (duration, BPM hint) without any cloud calls.
/// Profiles are stored locally and used for similarity matching.
class MusicDnaEngine {
  final PrefsManager _prefs;

  static const _kProfileCountKey = 'dna_profile_count';
  final Map<String, MusicDna> _cache = {};

  MusicDnaEngine({PrefsManager? prefs}) : _prefs = prefs ?? PrefsManager();

  /// Initialize and report profile count.
  Future<void> initialize() async {
    final count = _prefs.getInt(_kProfileCountKey) ?? 0;
    Logger.info('MusicDnaEngine initialized — $count profiles cached');
  }

  /// Analyse a track and build its DNA profile from available metadata.
  /// [bpm] is optional — if absent, tempo is estimated from duration.
  Future<MusicDna> analyse({
    required String songId,
    required int durationSeconds,
    double? bpm,
    bool isAcoustic = false,
  }) async {
    final normTempo = bpm != null
        ? ((bpm - 60) / 140).clamp(0.0, 1.0)
        : (durationSeconds / 300).clamp(0.0, 1.0);

    final dna = MusicDna(
      songId: songId,
      energy: _estimateEnergy(normTempo, isAcoustic),
      valence: 0.5,
      tempo: normTempo,
      acousticness: isAcoustic ? 0.8 : 0.3,
      danceability: (normTempo * 0.7 + 0.15).clamp(0.0, 1.0),
    );

    _cache[songId] = dna;
    await _persistCount();
    Logger.debug('MusicDnaEngine: analysed $songId (tempo=${normTempo.toStringAsFixed(2)})');
    return dna;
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

  // ── Private ───────────────────────────────────────────────

  double _estimateEnergy(double tempo, bool acoustic) {
    final base = tempo * 0.8;
    return acoustic ? (base * 0.5).clamp(0.0, 1.0) : base.clamp(0.0, 1.0);
  }

  Future<void> _persistCount() async {
    await _prefs.setInt(_kProfileCountKey, _cache.length);
  }
}

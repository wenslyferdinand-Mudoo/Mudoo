import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../models/audio_track.dart';
import '../logger.dart';

/// Statistiques d'écoute pour une piste
class TrackStats {
  final String trackId;
  final int playCount;
  final DateTime? lastPlayed;
  final bool isFavorite;

  const TrackStats({
    required this.trackId,
    required this.playCount,
    this.lastPlayed,
    this.isFavorite = false,
  });

  Map<String, dynamic> toJson() => {
    'trackId': trackId,
    'playCount': playCount,
    'lastPlayed': lastPlayed?.millisecondsSinceEpoch,
    'isFavorite': isFavorite,
  };

  factory TrackStats.fromJson(Map<String, dynamic> json) => TrackStats(
    trackId: json['trackId'] as String,
    playCount: (json['playCount'] as int?) ?? 0,
    lastPlayed: json['lastPlayed'] != null
        ? DateTime.fromMillisecondsSinceEpoch(json['lastPlayed'] as int)
        : null,
    isFavorite: (json['isFavorite'] as bool?) ?? false,
  );

  TrackStats copyWith({
    int? playCount,
    DateTime? lastPlayed,
    bool? isFavorite,
  }) => TrackStats(
    trackId: trackId,
    playCount: playCount ?? this.playCount,
    lastPlayed: lastPlayed ?? this.lastPlayed,
    isFavorite: isFavorite ?? this.isFavorite,
  );
}

/// Service de gestion de l'historique d'écoute
/// Persisté via SharedPreferences — jamais en DB pour éviter les crashs
class PlayHistoryService {
  static final PlayHistoryService _instance = PlayHistoryService._internal();
  factory PlayHistoryService() => _instance;
  PlayHistoryService._internal();

  static const String _keyStats = 'mudoo_play_stats';
  static const String _keyRecent = 'mudoo_recent_tracks';
  static const int _maxRecentTracks = 50;

  SharedPreferences? _prefs;
  Map<String, TrackStats> _statsCache = {};
  List<String> _recentTrackIds = [];
  final StreamController<void> _changesController =
      StreamController<void>.broadcast();

  /// Emits after a persisted history or favorite mutation.
  Stream<void> get changes => _changesController.stream;

  bool _isInitialized = false;

  /// Initialize — loads cache from SharedPreferences
  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      _prefs = await SharedPreferences.getInstance();
      await _loadCache();
      _isInitialized = true;
      Logger.info('PlayHistoryService initialized');
    } catch (e) {
      Logger.error('PlayHistoryService init failed: $e');
      _prefs = null;
      _isInitialized = false; // allow a later retry after transient storage failure
    }
  }

  Future<void> _loadCache() async {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('PlayHistoryService is not initialized');
    }

    final statsJson = prefs.getString(_keyStats);
    if (statsJson != null) {
      final decoded = jsonDecode(statsJson) as Map<String, dynamic>;
      _statsCache = decoded.map(
        (key, value) => MapEntry(
          key,
          TrackStats.fromJson(value as Map<String, dynamic>),
        ),
      );
    }

    final recentJson = prefs.getStringList(_keyRecent);
    if (recentJson != null) {
      _recentTrackIds = recentJson;
    }
  }

  Future<void> _ensureInitialized() async {
    if (!_isInitialized) await initialize();
    if (!_isInitialized || _prefs == null) {
      throw StateError('PlayHistoryService could not initialize storage');
    }
  }

  Future<void> _persist() async {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('PlayHistoryService is not initialized');
    }

    final previousStats = prefs.getString(_keyStats);
    final previousRecent = prefs.getStringList(_keyRecent);
    final encoded = jsonEncode(
      _statsCache.map((k, v) => MapEntry(k, v.toJson())),
    );

    try {
      final statsSaved = await prefs.setString(_keyStats, encoded);
      if (!statsSaved) {
        throw StateError('Failed to persist play statistics');
      }

      final recentSaved = await prefs.setStringList(
        _keyRecent,
        _recentTrackIds,
      );
      if (!recentSaved) {
        throw StateError('Failed to persist recent track IDs');
      }
    } catch (error) {
      // SharedPreferences has no multi-key transaction. Restore the previous
      // values best-effort so a partial write does not become the new baseline.
      try {
        if (previousStats == null) {
          await prefs.remove(_keyStats);
        } else {
          await prefs.setString(_keyStats, previousStats);
        }
        if (previousRecent == null) {
          await prefs.remove(_keyRecent);
        } else {
          await prefs.setStringList(_keyRecent, previousRecent);
        }
      } catch (rollbackError) {
        Logger.error('PlayHistory persistence rollback failed: $rollbackError');
      }
      rethrow;
    }
  }

  Future<void> _persistMutation(
    Map<String, TrackStats> previousStats,
    List<String> previousRecent,
  ) async {
    try {
      await _persist();
    } catch (_) {
      _statsCache = previousStats;
      _recentTrackIds = previousRecent;
      rethrow;
    }
  }

  /// Record a play event for a track.
  Future<void> recordPlay(AudioTrack track) => recordPlayById(track.id);

  /// Record a play event when only the stable track ID is available.
  Future<void> recordPlayById(String trackId) async {
    if (trackId.isEmpty) return;
    try {
      await _ensureInitialized();
      final previousStats = Map<String, TrackStats>.from(_statsCache);
      final previousRecent = List<String>.from(_recentTrackIds);
      final existing = _statsCache[trackId];
      _statsCache[trackId] =
          (existing ?? TrackStats(trackId: trackId, playCount: 0)).copyWith(
            playCount: (existing?.playCount ?? 0) + 1,
            lastPlayed: DateTime.now(),
          );

      _recentTrackIds.remove(trackId);
      _recentTrackIds.insert(0, trackId);
      if (_recentTrackIds.length > _maxRecentTracks) {
        _recentTrackIds = _recentTrackIds.take(_maxRecentTracks).toList();
      }

      await _persistMutation(previousStats, previousRecent);
      _changesController.add(null);
    } catch (e) {
      Logger.error('recordPlayById error: $e');
    }
  }

  /// Toggle favorite status for a track
  Future<void> toggleFavorite(String trackId) async {
    try {
      await _ensureInitialized();
      final previousStats = Map<String, TrackStats>.from(_statsCache);
      final previousRecent = List<String>.from(_recentTrackIds);
      final existing =
          _statsCache[trackId] ?? TrackStats(trackId: trackId, playCount: 0);
      _statsCache[trackId] = existing.copyWith(
        isFavorite: !existing.isFavorite,
      );
      await _persistMutation(previousStats, previousRecent);
      _changesController.add(null);
    } catch (e) {
      Logger.error('toggleFavorite error: $e');
    }
  }

  /// Get stats for a specific track
  TrackStats? getStats(String trackId) => _statsCache[trackId];

  /// Get recently played track IDs (ordered newest first)
  List<String> get recentTrackIds => List.unmodifiable(_recentTrackIds);

  /// Get most played tracks (sorted by play count descending)
  List<TrackStats> getMostPlayed({int limit = 20}) {
    final sorted = _statsCache.values.toList()
      ..sort((a, b) => b.playCount.compareTo(a.playCount));
    return sorted.take(limit).toList();
  }

  /// Get all favorite track IDs
  List<String> get favoriteTrackIds => _statsCache.values
      .where((s) => s.isFavorite)
      .map((s) => s.trackId)
      .toList();

  /// Check if a track is a favorite
  bool isFavorite(String trackId) => _statsCache[trackId]?.isFavorite ?? false;

  /// Get play count for a track
  int getPlayCount(String trackId) => _statsCache[trackId]?.playCount ?? 0;

  /// Set favorite status explicitly (instead of toggling)
  Future<void> setFavorite(String trackId, {required bool favorite}) async {
    try {
      await _ensureInitialized();
      final previousStats = Map<String, TrackStats>.from(_statsCache);
      final previousRecent = List<String>.from(_recentTrackIds);
      final existing =
          _statsCache[trackId] ?? TrackStats(trackId: trackId, playCount: 0);
      if (existing.isFavorite == favorite) return;
      _statsCache[trackId] = existing.copyWith(isFavorite: favorite);
      await _persistMutation(previousStats, previousRecent);
      _changesController.add(null);
    } catch (e) {
      Logger.error('setFavorite error: $e');
    }
  }

  /// Remove all favorites at once
  Future<void> clearFavorites() async {
    await _ensureInitialized();
    final previousStats = Map<String, TrackStats>.from(_statsCache);
    final previousRecent = List<String>.from(_recentTrackIds);
    try {
      for (final id in _statsCache.keys.toList()) {
        final s = _statsCache[id]!;
        if (s.isFavorite) {
          _statsCache[id] = s.copyWith(isFavorite: false);
        }
      }
      await _persistMutation(previousStats, previousRecent);
      _changesController.add(null);
    } catch (e) {
      Logger.error('clearFavorites error: $e');
    }
  }

  /// Total number of play events across all tracks
  int get totalPlayCount =>
      _statsCache.values.fold(0, (sum, s) => sum + s.playCount);

  /// True if any play history exists
  bool get hasHistory => _recentTrackIds.isNotEmpty;

  /// Number of unique tracks ever played
  int get uniqueTracksPlayed =>
      _statsCache.values.where((s) => s.playCount > 0).length;

  /// Returns stats for a list of track IDs (in order), skipping unknowns
  List<TrackStats> getStatsForIds(List<String> ids) {
    return ids.map((id) => _statsCache[id]).whereType<TrackStats>().toList();
  }

  /// Clear all history
  Future<void> clearHistory() async {
    await _ensureInitialized();
    final previousStats = Map<String, TrackStats>.from(_statsCache);
    final previousRecent = List<String>.from(_recentTrackIds);
    try {
      _statsCache.clear();
      _recentTrackIds.clear();
      await _persistMutation(previousStats, previousRecent);
      _changesController.add(null);
    } catch (e) {
      Logger.error('clearHistory error: $e');
    }
  }
}

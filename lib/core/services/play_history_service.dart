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

  bool _isInitialized = false;

  /// Broadcast stream — emits whenever play stats or favorites change.
  /// Riverpod providers can watch this via [playHistoryStreamProvider].
  final StreamController<void> _changeStream =
      StreamController<void>.broadcast();
  Stream<void> get changes => _changeStream.stream;

  void _notifyChange() {
    if (!_changeStream.isClosed) _changeStream.add(null);
  }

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
      _isInitialized = true; // continue without persistence
    }
  }

  Future<void> _loadCache() async {
    try {
      final statsJson = _prefs?.getString(_keyStats);
      if (statsJson != null) {
        final Map<String, dynamic> decoded =
            jsonDecode(statsJson) as Map<String, dynamic>;
        _statsCache = decoded.map(
          (k, v) => MapEntry(k, TrackStats.fromJson(v as Map<String, dynamic>)),
        );
      }
      final recentJson = _prefs?.getStringList(_keyRecent);
      if (recentJson != null) {
        _recentTrackIds = recentJson;
      }
    } catch (e) {
      Logger.error('PlayHistory load cache error: $e');
      _statsCache = {};
      _recentTrackIds = [];
    }
  }

  Future<void> _persist() async {
    try {
      final encoded = jsonEncode(
        _statsCache.map((k, v) => MapEntry(k, v.toJson())),
      );
      await _prefs?.setString(_keyStats, encoded);
      await _prefs?.setStringList(_keyRecent, _recentTrackIds);
    } catch (e) {
      Logger.error('PlayHistory persist error: $e');
    }
  }

  /// Record a play event using only the track ID (used by UnifiedAudioService)
  Future<void> recordPlayById(String trackId) async {
    try {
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
      await _persist();
      _notifyChange();
    } catch (e) {
      Logger.error('recordPlayById error: $e');
    }
  }

  /// Record a play event for a track
  Future<void> recordPlay(AudioTrack track) async {
    try {
      final existing = _statsCache[track.id];
      _statsCache[track.id] =
          (existing ?? TrackStats(trackId: track.id, playCount: 0)).copyWith(
            playCount: (existing?.playCount ?? 0) + 1,
            lastPlayed: DateTime.now(),
          );

      // Update recent list
      _recentTrackIds.remove(track.id);
      _recentTrackIds.insert(0, track.id);
      if (_recentTrackIds.length > _maxRecentTracks) {
        _recentTrackIds = _recentTrackIds.take(_maxRecentTracks).toList();
      }

      await _persist();
      _notifyChange();
    } catch (e) {
      Logger.error('recordPlay error: $e');
    }
  }

  /// Toggle favorite status for a track
  Future<void> toggleFavorite(String trackId) async {
    try {
      final existing =
          _statsCache[trackId] ?? TrackStats(trackId: trackId, playCount: 0);
      _statsCache[trackId] = existing.copyWith(
        isFavorite: !existing.isFavorite,
      );
      await _persist();
      _notifyChange();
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
      final existing =
          _statsCache[trackId] ?? TrackStats(trackId: trackId, playCount: 0);
      if (existing.isFavorite == favorite) return;
      _statsCache[trackId] = existing.copyWith(isFavorite: favorite);
      await _persist();
      _notifyChange();
    } catch (e) {
      Logger.error('setFavorite error: $e');
    }
  }

  /// Remove all favorites at once
  Future<void> clearFavorites() async {
    try {
      for (final id in _statsCache.keys.toList()) {
        final s = _statsCache[id]!;
        if (s.isFavorite) {
          _statsCache[id] = s.copyWith(isFavorite: false);
        }
      }
      await _persist();
      _notifyChange();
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
    try {
      _statsCache.clear();
      _recentTrackIds.clear();
      await _persist();
      _notifyChange();
    } catch (e) {
      Logger.error('clearHistory error: $e');
    }
  }
}

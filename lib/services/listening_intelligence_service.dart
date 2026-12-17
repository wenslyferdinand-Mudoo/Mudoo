import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/audio_track.dart';
import '../models/music_classification.dart';
import '../core/logger.dart';

/// Listening Intelligence Service for Mudoo Music Player
/// Tracks and persists user listening behavior and statistics
///
/// Features:
/// - Play count tracking
/// - Most played songs
/// - Recently played songs
/// - Liked songs (favorites)
/// - Listening session management
/// - Statistics persistence
/// - User behavior analytics
class ListeningIntelligenceService {
  static final ListeningIntelligenceService _instance =
      ListeningIntelligenceService._internal();
  factory ListeningIntelligenceService() => _instance;
  ListeningIntelligenceService._internal();

  static const String _playCountKey = 'listening_play_counts';
  static const String _recentlyPlayedKey = 'listening_recently_played';
  static const String _favoritesKey = 'listening_favorites';
  static const String _sessionsKey = 'listening_sessions';
  static const String _statisticsKey = 'listening_statistics';

  SharedPreferences? _prefs;
  bool _isInitialized = false;

  /// Initialize the service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _prefs = await SharedPreferences.getInstance();

      // Initialize data structures if they don't exist
      await _initializeDataStructures();

      _isInitialized = true;
      Logger.info('Listening Intelligence Service initialized');
    } catch (e) {
      Logger.error(
        'Failed to initialize Listening Intelligence Service',
        'Database',
        e,
      );
      rethrow;
    }
  }

  /// Initialize data structures
  Future<void> _initializeDataStructures() async {
    if (_prefs == null) return;

    // Initialize play counts
    if (!_prefs!.containsKey(_playCountKey)) {
      await _prefs!.setString(_playCountKey, jsonEncode({}));
    }

    // Initialize recently played
    if (!_prefs!.containsKey(_recentlyPlayedKey)) {
      await _prefs!.setString(_recentlyPlayedKey, jsonEncode([]));
    }

    // Initialize favorites
    if (!_prefs!.containsKey(_favoritesKey)) {
      await _prefs!.setString(_favoritesKey, jsonEncode([]));
    }

    // Initialize sessions
    if (!_prefs!.containsKey(_sessionsKey)) {
      await _prefs!.setString(_sessionsKey, jsonEncode([]));
    }

    // Initialize statistics
    if (!_prefs!.containsKey(_statisticsKey)) {
      final initialStats = ListeningStatistics(
        totalPlayTime: 0,
        totalSongsPlayed: 0,
        averageSessionDuration: 0,
        mostPlayedGenre: null,
        favoriteLanguage: null,
        lastUpdated: DateTime.now(),
      );
      await _prefs!.setString(
        _statisticsKey,
        jsonEncode(initialStats.toJson()),
      );
    }
  }

  // ========== PLAY COUNT TRACKING ==========

  /// Increment play count for a track
  Future<void> incrementPlayCount(AudioTrack track) async {
    if (!_isInitialized) await initialize();
    if (_prefs == null) return;

    try {
      final playCountsJson = _prefs!.getString(_playCountKey) ?? '{}';
      final playCounts = Map<String, dynamic>.from(
        jsonDecode(playCountsJson) as Map<dynamic, dynamic>,
      );

      final trackId = track.id;
      playCounts[trackId] = (playCounts[trackId] ?? 0) + 1;

      await _prefs!.setString(_playCountKey, jsonEncode(playCounts));

      // Add to recently played
      await addToRecentlyPlayed(track);

      Logger.debug('Play count incremented for track: ${track.title}');
    } catch (e) {
      Logger.error('Failed to increment play count: $e');
    }
  }

  /// Get play count for a specific track
  Future<int> getPlayCount(AudioTrack track) async {
    if (!_isInitialized) await initialize();
    if (_prefs == null) return 0;

    try {
      final playCountsJson = _prefs!.getString(_playCountKey) ?? '{}';
      final playCounts = Map<String, dynamic>.from(
        jsonDecode(playCountsJson) as Map<dynamic, dynamic>,
      );

      return (playCounts[track.id] as int?) ?? 0;
    } catch (e) {
      Logger.error('Failed to get play count', 'Database', e);
      return 0;
    }
  }

  /// Get most played tracks
  Future<List<AudioTrackWithStats>> getMostPlayedTracks({
    int limit = 20,
  }) async {
    if (!_isInitialized) await initialize();
    if (_prefs == null) return [];

    try {
      final playCountsJson = _prefs!.getString(_playCountKey) ?? '{}';
      final playCounts = Map<String, dynamic>.from(
        jsonDecode(playCountsJson) as Map<dynamic, dynamic>,
      );

      // Sort by play count and take top tracks
      final sortedEntries = playCounts.entries.toList()
        ..sort((a, b) => (b.value as int).compareTo(a.value as int));

      final results = <AudioTrackWithStats>[];
      for (int i = 0; i < sortedEntries.length && i < limit; i++) {
        final entry = sortedEntries[i];
        // Note: In a real implementation, you'd need to retrieve the actual AudioTrack
        // This is a simplified version that assumes track metadata is stored
        results.add(
          AudioTrackWithStats(
            trackId: entry.key,
            playCount: entry.value as int,
            lastPlayed:
                DateTime.now(), // Simplified - would track actual last played
          ),
        );
      }

      return results;
    } catch (e) {
      Logger.error('Failed to get most played tracks', 'Database', e);
      return [];
    }
  }

  // ========== RECENTLY PLAYED ==========

  /// Add track to recently played
  Future<void> addToRecentlyPlayed(AudioTrack track) async {
    if (!_isInitialized) await initialize();
    if (_prefs == null) return;

    try {
      final recentlyPlayedJson = _prefs!.getString(_recentlyPlayedKey) ?? '[]';
      final recentlyPlayed = List<Map<String, dynamic>>.from(
        jsonDecode(recentlyPlayedJson) as List<dynamic>,
      );

      // Remove if already exists
      recentlyPlayed.removeWhere((item) => item['trackId'] == track.id);

      // Add to beginning
      recentlyPlayed.insert(0, {
        'trackId': track.id,
        'title': track.title,
        'artist': track.artist,
        'playedAt': DateTime.now().toIso8601String(),
      });

      // Keep only last 50 items
      if (recentlyPlayed.length > 50) {
        recentlyPlayed.removeRange(50, recentlyPlayed.length);
      }

      await _prefs!.setString(_recentlyPlayedKey, jsonEncode(recentlyPlayed));

      Logger.debug('Track added to recently played: ${track.title}');
    } catch (e) {
      Logger.error('Failed to add to recently played', 'Database', e);
    }
  }

  /// Get recently played tracks
  Future<List<RecentlyPlayedTrack>> getRecentlyPlayedTracks({
    int limit = 20,
  }) async {
    if (!_isInitialized) await initialize();
    if (_prefs == null) return [];

    try {
      final recentlyPlayedJson = _prefs!.getString(_recentlyPlayedKey) ?? '[]';
      final recentlyPlayed = List<dynamic>.from(
        jsonDecode(recentlyPlayedJson) as List<dynamic>,
      );

      final results = recentlyPlayed
          .take(limit)
          .map(
            (item) =>
                RecentlyPlayedTrack.fromJson(item as Map<String, dynamic>),
          )
          .toList();

      return results;
    } catch (e) {
      Logger.error('Failed to get recently played tracks', 'Database', e);
      return [];
    }
  }

  // ========== FAVORITES MANAGEMENT ==========

  /// Add track to favorites
  Future<void> addToFavorites(AudioTrack track) async {
    if (!_isInitialized) await initialize();
    if (_prefs == null) return;

    try {
      final favoritesJson = _prefs!.getString(_favoritesKey) ?? '[]';
      final favorites = List<Map<String, dynamic>>.from(
        jsonDecode(favoritesJson) as List<dynamic>,
      );

      // Check if already in favorites
      if (!favorites.any((item) => item['trackId'] == track.id)) {
        favorites.add({
          'trackId': track.id,
          'title': track.title,
          'artist': track.artist,
          'album': track.album,
          'addedAt': DateTime.now().toIso8601String(),
        });

        await _prefs!.setString(_favoritesKey, jsonEncode(favorites));
        Logger.debug('Track added to favorites: ${track.title}');
      }
    } catch (e) {
      Logger.error('Failed to add to favorites', 'Database', e);
    }
  }

  /// Remove track from favorites
  Future<void> removeFromFavorites(AudioTrack track) async {
    if (!_isInitialized) await initialize();
    if (_prefs == null) return;

    try {
      final favoritesJson = _prefs!.getString(_favoritesKey) ?? '[]';
      final favorites = List<Map<String, dynamic>>.from(
        jsonDecode(favoritesJson) as List<dynamic>,
      );

      favorites.removeWhere((item) => item['trackId'] == track.id);

      await _prefs!.setString(_favoritesKey, jsonEncode(favorites));
      Logger.debug('Track removed from favorites: ${track.title}');
    } catch (e) {
      Logger.error('Failed to remove from favorites', 'Database', e);
    }
  }

  /// Check if track is in favorites
  Future<bool> isFavorite(AudioTrack track) async {
    if (!_isInitialized) await initialize();
    if (_prefs == null) return false;

    try {
      final favoritesJson = _prefs!.getString(_favoritesKey) ?? '[]';
      final favorites = List<Map<String, dynamic>>.from(
        jsonDecode(favoritesJson) as List<dynamic>,
      );

      return favorites.any((item) => item['trackId'] == track.id);
    } catch (e) {
      Logger.error('Failed to check favorite status', 'Database', e);
      return false;
    }
  }

  /// Get all favorite tracks
  Future<List<FavoriteTrack>> getFavoriteTracks() async {
    if (!_isInitialized) await initialize();
    if (_prefs == null) return [];

    try {
      final favoritesJson = _prefs!.getString(_favoritesKey) ?? '[]';
      final favorites = List<Map<String, dynamic>>.from(
        jsonDecode(favoritesJson) as List<dynamic>,
      );

      return favorites.map((item) => FavoriteTrack.fromJson(item)).toList();
    } catch (e) {
      Logger.error('Failed to get favorite tracks', 'Database', e);
      return [];
    }
  }

  // ========== SESSION MANAGEMENT ==========

  /// Start a listening session
  Future<String> startSession() async {
    if (!_isInitialized) await initialize();
    if (_prefs == null) return '';

    try {
      final sessionId = DateTime.now().millisecondsSinceEpoch.toString();
      final session = ListeningSession(
        id: sessionId,
        startTime: DateTime.now(),
        tracksPlayed: [],
        totalDuration: 0,
      );

      final sessionsJson = _prefs!.getString(_sessionsKey) ?? '[]';
      final sessions = List<dynamic>.from(
        jsonDecode(sessionsJson) as List<dynamic>,
      );
      sessions.add(session.toJson());

      await _prefs!.setString(_sessionsKey, jsonEncode(sessions));

      Logger.debug('Started listening session: $sessionId');
      return sessionId;
    } catch (e) {
      Logger.error('Failed to start session', 'Database', e);
      return '';
    }
  }

  /// End a listening session
  Future<void> endSession(String sessionId, {int totalDuration = 0}) async {
    if (!_isInitialized) await initialize();
    if (_prefs == null) return;

    try {
      final sessionsJson = _prefs!.getString(_sessionsKey) ?? '[]';
      final sessions = List<dynamic>.from(
        jsonDecode(sessionsJson) as List<dynamic>,
      );

      final sessionIndex = sessions.indexWhere((s) => s['id'] == sessionId);
      if (sessionIndex != -1) {
        sessions[sessionIndex]['endTime'] = DateTime.now().toIso8601String();
        sessions[sessionIndex]['totalDuration'] = totalDuration;

        await _prefs!.setString(_sessionsKey, jsonEncode(sessions));

        // Update overall statistics
        await _updateStatistics();

        Logger.debug('Ended listening session: $sessionId');
      }
    } catch (e) {
      Logger.error('Failed to end session', 'Database', e);
    }
  }

  // ========== STATISTICS & ANALYTICS ==========

  /// Get comprehensive listening statistics
  Future<ListeningStatistics> getStatistics() async {
    if (!_isInitialized) await initialize();
    if (_prefs == null) return ListeningStatistics.empty();

    try {
      final statsJson = _prefs!.getString(_statisticsKey) ?? '{}';
      return ListeningStatistics.fromJson(
        jsonDecode(statsJson) as Map<String, dynamic>,
      );
    } catch (e) {
      Logger.error('Failed to get statistics', 'Database', e);
      return ListeningStatistics.empty();
    }
  }

  /// Update overall statistics
  Future<void> _updateStatistics() async {
    if (_prefs == null) return;

    try {
      // Get all data
      final playCountsJson = _prefs!.getString(_playCountKey) ?? '{}';
      final sessionsJson = _prefs!.getString(_sessionsKey) ?? '[]';

      final playCounts = Map<String, dynamic>.from(
        jsonDecode(playCountsJson) as Map<dynamic, dynamic>,
      );
      final sessions = List<dynamic>.from(
        jsonDecode(sessionsJson) as List<dynamic>,
      );

      // Calculate statistics
      int totalPlayTime = 0;
      int totalSongsPlayed = playCounts.values.fold(
        0,
        (sum, count) => sum + (count as int),
      );

      // Calculate session statistics
      final completedSessions = sessions.where((s) => s['endTime'] != null);
      int totalSessionDuration = 0;

      for (final session in completedSessions) {
        if (session['totalDuration'] != null) {
          totalSessionDuration += session['totalDuration'] as int;
        }
      }

      double averageSessionDuration = completedSessions.isNotEmpty
          ? totalSessionDuration / completedSessions.length
          : 0.0;

      // Update statistics
      final stats = ListeningStatistics(
        totalPlayTime: totalPlayTime,
        totalSongsPlayed: totalSongsPlayed,
        averageSessionDuration: averageSessionDuration,
        mostPlayedGenre: null, // Would calculate from classification data
        favoriteLanguage: null, // Would calculate from classification data
        lastUpdated: DateTime.now(),
      );

      await _prefs!.setString(_statisticsKey, jsonEncode(stats.toJson()));
    } catch (e) {
      Logger.error('Failed to update statistics', 'Database', e);
    }
  }

  /// Clear all listening data
  Future<void> clearAllData() async {
    if (!_isInitialized) await initialize();
    if (_prefs == null) return;

    try {
      await _prefs!.remove(_playCountKey);
      await _prefs!.remove(_recentlyPlayedKey);
      await _prefs!.remove(_favoritesKey);
      await _prefs!.remove(_sessionsKey);
      await _prefs!.remove(_statisticsKey);

      await _initializeDataStructures();

      Logger.info('All listening intelligence data cleared');
    } catch (e) {
      Logger.error('Failed to clear data', 'Database', e);
    }
  }
}

// ========== DATA MODELS ==========

/// Track with play statistics
class AudioTrackWithStats {
  final String trackId;
  final int playCount;
  final DateTime lastPlayed;

  const AudioTrackWithStats({
    required this.trackId,
    required this.playCount,
    required this.lastPlayed,
  });
}

/// Recently played track
class RecentlyPlayedTrack {
  final String trackId;
  final String title;
  final String artist;
  final DateTime playedAt;

  const RecentlyPlayedTrack({
    required this.trackId,
    required this.title,
    required this.artist,
    required this.playedAt,
  });

  factory RecentlyPlayedTrack.fromJson(Map<String, dynamic> json) {
    return RecentlyPlayedTrack(
      trackId: json['trackId'] as String,
      title: json['title'] as String,
      artist: json['artist'] as String,
      playedAt: DateTime.parse(json['playedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'trackId': trackId,
      'title': title,
      'artist': artist,
      'playedAt': playedAt.toIso8601String(),
    };
  }
}

/// Favorite track
class FavoriteTrack {
  final String trackId;
  final String title;
  final String artist;
  final String album;
  final DateTime addedAt;

  const FavoriteTrack({
    required this.trackId,
    required this.title,
    required this.artist,
    required this.album,
    required this.addedAt,
  });

  factory FavoriteTrack.fromJson(Map<String, dynamic> json) {
    return FavoriteTrack(
      trackId: json['trackId'] as String,
      title: json['title'] as String,
      artist: json['artist'] as String,
      album: json['album'] as String,
      addedAt: DateTime.parse(json['addedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'trackId': trackId,
      'title': title,
      'artist': artist,
      'album': album,
      'addedAt': addedAt.toIso8601String(),
    };
  }
}

/// Listening session
class ListeningSession {
  final String id;
  final DateTime startTime;
  final DateTime? endTime;
  final List<String> tracksPlayed;
  final int totalDuration;

  const ListeningSession({
    required this.id,
    required this.startTime,
    this.endTime,
    this.tracksPlayed = const [],
    this.totalDuration = 0,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'tracksPlayed': tracksPlayed,
      'totalDuration': totalDuration,
    };
  }
}

/// Listening statistics
class ListeningStatistics {
  final int totalPlayTime;
  final int totalSongsPlayed;
  final double averageSessionDuration;
  final MusicGenre? mostPlayedGenre;
  final MusicLanguage? favoriteLanguage;
  final DateTime lastUpdated;

  const ListeningStatistics({
    required this.totalPlayTime,
    required this.totalSongsPlayed,
    required this.averageSessionDuration,
    this.mostPlayedGenre,
    this.favoriteLanguage,
    required this.lastUpdated,
  });

  factory ListeningStatistics.empty() {
    return ListeningStatistics(
      totalPlayTime: 0,
      totalSongsPlayed: 0,
      averageSessionDuration: 0.0,
      lastUpdated: DateTime.now(),
    );
  }

  factory ListeningStatistics.fromJson(Map<String, dynamic> json) {
    return ListeningStatistics(
      totalPlayTime: json['totalPlayTime'] as int? ?? 0,
      totalSongsPlayed: json['totalSongsPlayed'] as int? ?? 0,
      averageSessionDuration:
          (json['averageSessionDuration'] as num?)?.toDouble() ?? 0.0,
      mostPlayedGenre: json['mostPlayedGenre'] != null
          ? MusicGenre.values.firstWhere(
              (g) => g.name == json['mostPlayedGenre'],
            )
          : null,
      favoriteLanguage: json['favoriteLanguage'] != null
          ? MusicLanguage.values.firstWhere(
              (l) => l.name == json['favoriteLanguage'],
            )
          : null,
      lastUpdated: DateTime.parse(json['lastUpdated'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalPlayTime': totalPlayTime,
      'totalSongsPlayed': totalSongsPlayed,
      'averageSessionDuration': averageSessionDuration,
      'mostPlayedGenre': mostPlayedGenre?.name,
      'favoriteLanguage': favoriteLanguage?.name,
      'lastUpdated': lastUpdated.toIso8601String(),
    };
  }

  Duration get totalPlayTimeDuration => Duration(milliseconds: totalPlayTime);
  Duration get averageSessionDurationDuration =>
      Duration(milliseconds: averageSessionDuration.toInt());

  @override
  String toString() {
    return 'ListeningStatistics(totalSongs: $totalSongsPlayed, avgSession: ${averageSessionDurationDuration.inMinutes}min)';
  }
}

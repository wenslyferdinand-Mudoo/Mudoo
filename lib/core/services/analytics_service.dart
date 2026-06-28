// cspell:disable
import 'dart:math';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../database/database_service.dart';
import '../logger.dart';

/// =====================================================
/// ANALYTICS MODELS
/// =====================================================

class ListeningStats {
  final int totalPlays;
  final int totalDurationMs;
  final int uniqueTracks;
  final int uniqueArtists;
  final List<TopItem> topTracks;
  final List<TopItem> topArtists;
  final List<TopItem> topGenres;
  final Map<String, int> listeningByHour;
  final Map<String, int> listeningByDay;

  ListeningStats({
    required this.totalPlays,
    required this.totalDurationMs,
    required this.uniqueTracks,
    required this.uniqueArtists,
    required this.topTracks,
    required this.topArtists,
    required this.topGenres,
    required this.listeningByHour,
    required this.listeningByDay,
  });
}

class TopItem {
  final String id;
  final String name;
  final String? subtitle;
  final int count;
  final int? durationMs;

  TopItem({
    required this.id,
    required this.name,
    this.subtitle,
    required this.count,
    this.durationMs,
  });
}

class YearlyWrapped {
  final int year;
  final int totalMinutes;
  final int totalTracks;
  final String topTrackId;
  final String topArtist;
  final String topGenre;
  final int streakDays;
  final Map<String, dynamic> insights;

  YearlyWrapped({
    required this.year,
    required this.totalMinutes,
    required this.totalTracks,
    required this.topTrackId,
    required this.topArtist,
    required this.topGenre,
    required this.streakDays,
    required this.insights,
  });
}

/// =====================================================
/// ANALYTICS SERVICE
/// Combined Firebase and Offline Wrapped-style analytics
/// =====================================================
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  final MudooDatabase _database = MudooDatabase();
  FirebaseAnalytics? _firebaseAnalytics;
  bool _initialized = false;
  bool _firebaseEnabled = true;

  /// ============================================
  /// INITIALIZATION
  /// ============================================

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      _firebaseAnalytics = FirebaseAnalytics.instance;
      await _firebaseAnalytics!.setAnalyticsCollectionEnabled(true);
      await _setDefaultUserProperties();
      _initialized = true;
      Logger.info('AnalyticsService initialized successfully');
    } catch (e) {
      Logger.error('Failed to initialize Firebase Analytics: $e');
      _initialized = true; // Still initialized for offline stats
    }
  }

  Future<void> _setDefaultUserProperties() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await _firebaseAnalytics!.setUserId(id: user.uid);
        await _firebaseAnalytics!.setUserProperty(
          name: 'authentication_status',
          value: 'authenticated',
        );
      } else {
        await _firebaseAnalytics!.setUserProperty(
          name: 'authentication_status',
          value: 'anonymous',
        );
      }
    } catch (e) {
      Logger.warning('Error setting default user properties: $e');
    }
  }

  /// =====================================================
  /// OFFLINE STATS CALCULATION
  /// =====================================================

  Future<ListeningStats> getStats({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = await _database.database;
    final start = startDate?.millisecondsSinceEpoch ??
        DateTime.now().subtract(const Duration(days: 30)).millisecondsSinceEpoch;
    final end = endDate?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch;

    // Basic stats
    final playStats = await db.rawQuery('''
      SELECT 
        COUNT(*) as total_plays,
        SUM(duration_listened_ms) as total_duration,
        COUNT(DISTINCT track_id) as unique_tracks
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''', [start, end]);

    // Top tracks
    final topTracksData = await db.rawQuery('''
      SELECT 
        t.id,
        t.title,
        t.artist,
        COUNT(*) as play_count,
        SUM(lh.duration_listened_ms) as duration
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ?
      GROUP BY t.id
      ORDER BY play_count DESC
      LIMIT 10
    ''', [start, end]);

    // Top artists
    final topArtistsData = await db.rawQuery('''
      SELECT 
        t.artist,
        COUNT(*) as play_count,
        SUM(lh.duration_listened_ms) as duration
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ?
      GROUP BY t.artist
      ORDER BY play_count DESC
      LIMIT 10
    ''', [start, end]);

    // Top genres
    final topGenresData = await db.rawQuery('''
      SELECT 
        t.genre,
        COUNT(*) as play_count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ? AND t.genre IS NOT NULL
      GROUP BY t.genre
      ORDER BY play_count DESC
      LIMIT 10
    ''', [start, end]);

    // Listening patterns by hour
    final hourlyData = await db.rawQuery('''
      SELECT 
        (played_at / 3600000 % 24) as hour,
        COUNT(*) as count
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
      GROUP BY hour
      ORDER BY hour
    ''', [start, end]);

    // Listening patterns by day
    final dailyData = await db.rawQuery('''
      SELECT 
        (played_at / 86400000 % 7) as day,
        COUNT(*) as count
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
      GROUP BY day
      ORDER BY day
    ''', [start, end]);

    // Unique artists count
    final artistCount = await db.rawQuery('''
      SELECT COUNT(DISTINCT t.artist) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ?
    ''', [start, end]);

    return ListeningStats(
      totalPlays: playStats.first['total_plays'] as int? ?? 0,
      totalDurationMs: playStats.first['total_duration'] as int? ?? 0,
      uniqueTracks: playStats.first['unique_tracks'] as int? ?? 0,
      uniqueArtists: artistCount.first['count'] as int? ?? 0,
      topTracks: topTracksData.map((t) => TopItem(
        id: t['id'] as String,
        name: t['title'] as String,
        subtitle: t['artist'] as String?,
        count: t['play_count'] as int,
        durationMs: t['duration'] as int?,
      )).toList(),
      topArtists: topArtistsData.map((a) => TopItem(
        id: a['artist'] as String,
        name: a['artist'] as String,
        count: a['play_count'] as int,
        durationMs: a['duration'] as int?,
      )).toList(),
      topGenres: topGenresData.map((g) => TopItem(
        id: g['genre'] as String,
        name: g['genre'] as String,
        count: g['play_count'] as int,
      )).toList(),
      listeningByHour: Map.fromEntries(
        hourlyData.map((h) => MapEntry(
          '${h['hour']}:00',
          h['count'] as int,
        )),
      ),
      listeningByDay: Map.fromEntries(
        dailyData.map((d) => MapEntry(
          _dayName((d['day'] as int)),
          d['count'] as int,
        )),
      ),
    );
  }

  /// =====================================================
  /// YEARLY WRAPPED
  /// =====================================================

  Future<YearlyWrapped> getYearlyWrapped(int year) async {
    final db = await _database.database;
    final start = DateTime(year, 1, 1).millisecondsSinceEpoch;
    final end = DateTime(year + 1, 1, 1).millisecondsSinceEpoch;

    final durationData = await db.rawQuery('''
      SELECT SUM(duration_listened_ms) as total
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''', [start, end]);

    final totalMinutes = ((durationData.first['total'] as int? ?? 0) / 60000).round();

    final topTrackData = await db.rawQuery('''
      SELECT t.id, t.title, t.artist, COUNT(*) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ?
      GROUP BY t.id
      ORDER BY count DESC
      LIMIT 1
    ''', [start, end]);

    final topTrackId = topTrackData.isNotEmpty
        ? topTrackData.first['id'] as String
        : '';

    final topArtistData = await db.rawQuery('''
      SELECT t.artist, COUNT(*) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ?
      GROUP BY t.artist
      ORDER BY count DESC
      LIMIT 1
    ''', [start, end]);

    final topArtist = topArtistData.isNotEmpty
        ? topArtistData.first['artist'] as String
        : '';

    final topGenreData = await db.rawQuery('''
      SELECT t.genre, COUNT(*) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ? AND t.genre IS NOT NULL
      GROUP BY t.genre
      ORDER BY count DESC
      LIMIT 1
    ''', [start, end]);

    final topGenre = topGenreData.isNotEmpty
        ? topGenreData.first['genre'] as String
        : '';

    final tracksData = await db.rawQuery('''
      SELECT COUNT(DISTINCT track_id) as count
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''', [start, end]);

    final totalTracks = tracksData.first['count'] as int? ?? 0;
    final streakDays = await _calculateStreak(year);
    final insights = await _generateInsights(year, start, end);

    return YearlyWrapped(
      year: year,
      totalMinutes: totalMinutes,
      totalTracks: totalTracks,
      topTrackId: topTrackId,
      topArtist: topArtist,
      topGenre: topGenre,
      streakDays: streakDays,
      insights: insights,
    );
  }

  Future<int> _calculateStreak(int year) async {
    final db = await _database.database;
    final start = DateTime(year, 1, 1).millisecondsSinceEpoch;
    final end = DateTime(year + 1, 1, 1).millisecondsSinceEpoch;

    final daysData = await db.rawQuery('''
      SELECT DISTINCT (played_at / 86400000) as day
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
      ORDER BY day
    ''', [start, end]);

    if (daysData.isEmpty) return 0;

    final days = daysData.map((d) => d['day'] as int).toList();
    
    int maxStreak = 1;
    int currentStreak = 1;

    for (int i = 1; i < days.length; i++) {
      if (days[i] == days[i - 1] + 1) {
        currentStreak++;
        maxStreak = max(maxStreak, currentStreak);
      } else {
        currentStreak = 1;
      }
    }

    return maxStreak;
  }

  Future<Map<String, dynamic>> _generateInsights(int year, int start, int end) async {
    final db = await _database.database;
    final insights = <String, dynamic>{};

    final peakMonth = await db.rawQuery('''
      SELECT (played_at / 2628000000 % 12) as month, COUNT(*) as count
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
      GROUP BY month
      ORDER BY count DESC
      LIMIT 1
    ''', [start, end]);

    if (peakMonth.isNotEmpty) {
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      insights['peakMonth'] = months[peakMonth.first['month'] as int];
    }

    final weekendVsWeekday = await db.rawQuery('''
      SELECT 
        SUM(CASE WHEN (played_at / 86400000 % 7) >= 5 THEN 1 ELSE 0 END) as weekend,
        SUM(CASE WHEN (played_at / 86400000 % 7) < 5 THEN 1 ELSE 0 END) as weekday
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''', [start, end]);

    if (weekendVsWeekday.isNotEmpty) {
      final weekend = weekendVsWeekday.first['weekend'] as int? ?? 0;
      final weekday = weekendVsWeekday.first['weekday'] as int? ?? 0;
      final total = weekend + weekday;
      insights['weekendRatio'] = total > 0 ? weekend / total : 0.0;
    }

    final avgSession = await db.rawQuery('''
      SELECT AVG(duration_listened_ms) as avg
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''', [start, end]);

    if (avgSession.isNotEmpty) {
      final avgMs = (avgSession.first['avg'] as num? ?? 0).round();
      insights['avgSessionMinutes'] = (avgMs / 60000).round();
    }

    final peakHour = await db.rawQuery('''
      SELECT (played_at / 3600000 % 24) as hour, COUNT(*) as count
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
      GROUP BY hour
      ORDER BY count DESC
      LIMIT 1
    ''', [start, end]);

    if (peakHour.isNotEmpty) {
      insights['peakHour'] = '${peakHour.first['hour']}:00';
    }

    return insights;
  }

  /// ============================================
  /// FIREBASE ANALYTICS LOGGING
  /// ============================================

  Future<void> logEvent(String name, Map<String, dynamic> params) async {
    if (!_initialized || !_firebaseEnabled || _firebaseAnalytics == null) return;
    try {
      await _firebaseAnalytics!.logEvent(
        name: name,
        parameters: params.map((key, value) => MapEntry(key, value as Object)),
      );
    } catch (e) {
      Logger.warning('Error logging Firebase event $name: $e');
    }
  }

  Future<void> logSongPlayed(dynamic track, {String? source}) async {
    // track can be Song or AudioTrack or MediaTrack
    final trackId = track.id.toString();
    final title = track.title.toString();

    await logEvent('song_played', {
      'song_id': trackId,
      'song_title': title,
      'source': source ?? 'library',
    });

    // Also record in local history
    await _database.recordPlayEvent(
      trackId: trackId,
      durationListenedMs: 0, // Should be updated on completion/pause
      context: source,
    );
  }

  /// ============================================
  /// CONFIGURATION
  /// ============================================

  Future<void> setFirebaseEnabled(bool enabled) async {
    _firebaseEnabled = enabled;
    if (_firebaseAnalytics != null) {
      await _firebaseAnalytics!.setAnalyticsCollectionEnabled(enabled);
    }
  }

  String _dayName(int day) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[day % 7];
  }
}

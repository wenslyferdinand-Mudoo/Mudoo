// cspell:disable
import 'dart:convert';
import 'dart:math';
import 'package:sqflite/sqflite.dart';
import '../database/database_service.dart';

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
/// LISTENING ANALYTICS SERVICE
/// Offline Wrapped-style analytics
/// =====================================================
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  final MudooDatabase _database = MudooDatabase.instance;

  /// =====================================================
  /// STATS CALCULATION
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

  String _dayName(int day) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[day % 7];
  }

  /// =====================================================
  /// YEARLY WRAPPED
  /// =====================================================

  Future<YearlyWrapped> getYearlyWrapped(int year) async {
    final db = await _database.database;
    final start = DateTime(year, 1, 1).millisecondsSinceEpoch;
    final end = DateTime(year + 1, 1, 1).millisecondsSinceEpoch;

    // Total listening time
    final durationData = await db.rawQuery('''
      SELECT SUM(duration_listened_ms) as total
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''', [start, end]);

    final totalMinutes = ((durationData.first['total'] as int? ?? 0) / 60000).round();

    // Top track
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

    // Top artist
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

    // Top genre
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

    // Total unique tracks
    final tracksData = await db.rawQuery('''
      SELECT COUNT(DISTINCT track_id) as count
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''', [start, end]);

    final totalTracks = tracksData.first['count'] as int? ?? 0;

    // Calculate streak (consecutive days with listening)
    final streakDays = await _calculateStreak(year);

    // Generate insights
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

    // Get all days with listening activity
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

    // Peak listening month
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

    // Weekend vs weekday listening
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
      insights['weekendRatio'] = weekend / (weekend + weekday);
    }

    // Average session length
    final avgSession = await db.rawQuery('''
      SELECT AVG(duration_listened_ms) as avg
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''', [start, end]);

    if (avgSession.isNotEmpty) {
      final avgMs = avgSession.first['avg'] as int? ?? 0;
      insights['avgSessionMinutes'] = (avgMs / 60000).round();
    }

    // Most active hour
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

  /// =====================================================
  /// MOOD ANALYSIS
  /// =====================================================

  Future<Map<String, double>> getMoodDistribution({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = await _database.database;
    final start = startDate?.millisecondsSinceEpoch ??
        DateTime.now().subtract(const Duration(days: 30)).millisecondsSinceEpoch;
    final end = endDate?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch;

    // Map genres to moods (simplified heuristic)
    final moodMapping = {
      'rock': 'energetic',
      'pop': 'happy',
      'jazz': 'relaxed',
      'classical': 'calm',
      'electronic': 'energetic',
      'hip hop': 'energetic',
      'r&b': 'romantic',
      'soul': 'emotional',
      'country': 'nostalgic',
      'folk': 'peaceful',
      'metal': 'intense',
      'blues': 'melancholic',
    };

    final genreData = await db.rawQuery('''
      SELECT LOWER(t.genre) as genre, COUNT(*) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ? AND t.genre IS NOT NULL
      GROUP BY LOWER(t.genre)
    ''', [start, end]);

    final moodCounts = <String, int>{};
    var total = 0;

    for (final row in genreData) {
      final genre = row['genre'] as String;
      final count = row['count'] as int;
      
      for (final entry in moodMapping.entries) {
        if (genre.contains(entry.key)) {
          moodCounts[entry.value] = (moodCounts[entry.value] ?? 0) + count;
          total += count;
          break;
        }
      }
    }

    // Convert to percentages
    final distribution = <String, double>{};
    if (total > 0) {
      for (final entry in moodCounts.entries) {
        distribution[entry.key] = entry.value / total;
      }
    }

    return distribution;
  }

  /// =====================================================
  /// AGGREGATION
  /// =====================================================

  Future<void> aggregateDailyStats() async {
    final db = await _database.database;
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final start = DateTime(yesterday.year, yesterday.month, yesterday.day).millisecondsSinceEpoch;
    final end = start + 86400000;

    // Calculate daily stats
    final stats = await getStats(
      startDate: DateTime.fromMillisecondsSinceEpoch(start),
      endDate: DateTime.fromMillisecondsSinceEpoch(end),
    );

    // Store aggregated data
    await db.insert(
      'listening_analytics',
      {
        'period_type': 'daily',
        'period_start': start,
        'period_end': end,
        'total_plays': stats.totalPlays,
        'total_duration_ms': stats.totalDurationMs,
        'unique_tracks': stats.uniqueTracks,
        'unique_artists': stats.uniqueArtists,
        'top_genres': jsonEncode(stats.topGenres.take(5).map((g) => g.name).toList()),
        'top_artists': jsonEncode(stats.topArtists.take(5).map((a) => a.name).toList()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get listening trends over time
  Future<List<Map<String, dynamic>>> getTrends({
    required DateTime start,
    required DateTime end,
    String granularity = 'daily', // daily, weekly, monthly
  }) async {
    final db = await _database.database;
    final startMs = start.millisecondsSinceEpoch;
    final endMs = end.millisecondsSinceEpoch;

    String groupBy;
    int interval;

    switch (granularity) {
      case 'weekly':
        groupBy = '(played_at / 604800000)';
        interval = 604800000;
        break;
      case 'monthly':
        groupBy = '(played_at / 2628000000)';
        interval = 2628000000;
        break;
      case 'daily':
      default:
        groupBy = '(played_at / 86400000)';
        interval = 86400000;
        break;
    }

    final data = await db.rawQuery('''
      SELECT 
        $groupBy as period,
        COUNT(*) as plays,
        SUM(duration_listened_ms) as duration
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
      GROUP BY period
      ORDER BY period
    ''', [startMs, endMs]);

    return data.map((row) => {
      'date': DateTime.fromMillisecondsSinceEpoch((row['period'] as int) * interval).toIso8601String(),
      'plays': row['plays'],
      'durationMinutes': ((row['duration'] as int? ?? 0) / 60000).round(),
    }).toList();
  }
}

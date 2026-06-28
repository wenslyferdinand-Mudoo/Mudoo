import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_service.dart';

class AnalyticsRepository {
  final MudooDatabase _db;

  AnalyticsRepository({MudooDatabase? db}) : _db = db ?? MudooDatabase();

  Future<Map<String, dynamic>> getBasicPlayStats(int start, int end) async {
    final db = await _db.database;
    final results = await db.rawQuery('''
      SELECT
        COUNT(*) as total_plays,
        SUM(duration_listened_ms) as total_duration,
        COUNT(DISTINCT track_id) as unique_tracks
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''', [start, end]);
    return results.first;
  }

  Future<List<Map<String, dynamic>>> getTopTracks(int start, int end, int limit) async {
    final db = await _db.database;
    return await db.rawQuery('''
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
      LIMIT ?
    ''', [start, end, limit]);
  }

  Future<List<Map<String, dynamic>>> getTopArtists(int start, int end, int limit) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT
        t.artist,
        COUNT(*) as play_count,
        SUM(lh.duration_listened_ms) as duration
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ?
      GROUP BY t.artist
      ORDER BY play_count DESC
      LIMIT ?
    ''', [start, end, limit]);
  }

  Future<List<Map<String, dynamic>>> getTopGenres(int start, int end, int limit) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT
        t.genre,
        COUNT(*) as play_count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ? AND t.genre IS NOT NULL
      GROUP BY t.genre
      ORDER BY play_count DESC
      LIMIT ?
    ''', [start, end, limit]);
  }

  Future<List<Map<String, dynamic>>> getHourlyPatterns(int start, int end) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT
        (played_at / 3600000 % 24) as hour,
        COUNT(*) as count
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
      GROUP BY hour
      ORDER BY hour
    ''', [start, end]);
  }

  Future<List<Map<String, dynamic>>> getDailyPatterns(int start, int end) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT
        (played_at / 86400000 % 7) as day,
        COUNT(*) as count
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
      GROUP BY day
      ORDER BY day
    ''', [start, end]);
  }

  Future<int> getUniqueArtistCount(int start, int end) async {
    final db = await _db.database;
    final results = await db.rawQuery('''
      SELECT COUNT(DISTINCT t.artist) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ?
    ''', [start, end]);
    return results.first['count'] as int? ?? 0;
  }

  Future<int?> getTotalListeningTime(int start, int end) async {
    final db = await _db.database;
    final results = await db.rawQuery('''
      SELECT SUM(duration_listened_ms) as total
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''', [start, end]);
    return results.first['total'] as int?;
  }

  Future<List<Map<String, dynamic>>> getTopTrackOfYear(int start, int end) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT t.id, t.title, t.artist, COUNT(*) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ?
      GROUP BY t.id
      ORDER BY count DESC
      LIMIT 1
    ''', [start, end]);
  }

  Future<List<Map<String, dynamic>>> getTopArtistOfYear(int start, int end) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT t.artist, COUNT(*) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ?
      GROUP BY t.artist
      ORDER BY count DESC
      LIMIT 1
    ''', [start, end]);
  }

  Future<List<Map<String, dynamic>>> getTopGenreOfYear(int start, int end) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT t.genre, COUNT(*) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ? AND t.genre IS NOT NULL
      GROUP BY t.genre
      ORDER BY count DESC
      LIMIT 1
    ''', [start, end]);
  }

  Future<int> getUniqueTrackCount(int start, int end) async {
    final db = await _db.database;
    final results = await db.rawQuery('''
      SELECT COUNT(DISTINCT track_id) as count
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''', [start, end]);
    return results.first['count'] as int? ?? 0;
  }

  Future<List<int>> getActiveDays(int start, int end) async {
    final db = await _db.database;
    final results = await db.rawQuery('''
      SELECT DISTINCT (played_at / 86400000) as day
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
      ORDER BY day
    ''', [start, end]);
    return results.map((d) => d['day'] as int).toList();
  }

  Future<List<Map<String, dynamic>>> getPeakMonth(int start, int end) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT (played_at / 2628000000 % 12) as month, COUNT(*) as count
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
      GROUP BY month
      ORDER BY count DESC
      LIMIT 1
    ''', [start, end]);
  }

  Future<Map<String, dynamic>?> getWeekendVsWeekday(int start, int end) async {
    final db = await _db.database;
    final results = await db.rawQuery('''
      SELECT
        SUM(CASE WHEN (played_at / 86400000 % 7) >= 5 THEN 1 ELSE 0 END) as weekend,
        SUM(CASE WHEN (played_at / 86400000 % 7) < 5 THEN 1 ELSE 0 END) as weekday
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''', [start, end]);
    return results.isNotEmpty ? results.first : null;
  }

  Future<double?> getAvgSessionLength(int start, int end) async {
    final db = await _db.database;
    final results = await db.rawQuery('''
      SELECT AVG(duration_listened_ms) as avg
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''', [start, end]);
    return (results.first['avg'] as num?)?.toDouble();
  }

  Future<List<Map<String, dynamic>>> getPeakHour(int start, int end) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT (played_at / 3600000 % 24) as hour, COUNT(*) as count
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
      GROUP BY hour
      ORDER BY count DESC
      LIMIT 1
    ''', [start, end]);
  }

  Future<List<Map<String, dynamic>>> getGenreData(int start, int end) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT LOWER(t.genre) as genre, COUNT(*) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ? AND t.genre IS NOT NULL
      GROUP BY LOWER(t.genre)
    ''', [start, end]);
  }

  Future<void> saveDailyStats(Map<String, dynamic> stats) async {
    final db = await _db.database;
    await db.insert(
      'listening_analytics',
      stats,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getTrendData(String groupBy, int start, int end) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT
        $groupBy as period,
        COUNT(*) as plays,
        SUM(duration_listened_ms) as duration
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
      GROUP BY period
      ORDER BY period
    ''', [start, end]);
  }
}

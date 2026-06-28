// cspell:disable
import 'dart:convert';
import 'dart:math';
import '../../features/analytics/repositories/analytics_repository.dart';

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

  final AnalyticsRepository _repository = AnalyticsRepository();

  /// =====================================================
  /// STATS CALCULATION
  /// =====================================================

  Future<ListeningStats> getStats({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final start = startDate?.millisecondsSinceEpoch ??
        DateTime.now().subtract(const Duration(days: 30)).millisecondsSinceEpoch;
    final end = endDate?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch;

    // Basic stats
    final playStats = await _repository.getBasicPlayStats(start, end);

    // Top tracks
    final topTracksData = await _repository.getTopTracks(start, end, 10);

    // Top artists
    final topArtistsData = await _repository.getTopArtists(start, end, 10);

    // Top genres
    final topGenresData = await _repository.getTopGenres(start, end, 10);

    // Listening patterns by hour
    final hourlyData = await _repository.getHourlyPatterns(start, end);

    // Listening patterns by day
    final dailyData = await _repository.getDailyPatterns(start, end);

    // Unique artists count
    final artistCount = await _repository.getUniqueArtistCount(start, end);

    return ListeningStats(
      totalPlays: playStats['total_plays'] as int? ?? 0,
      totalDurationMs: playStats['total_duration'] as int? ?? 0,
      uniqueTracks: playStats['unique_tracks'] as int? ?? 0,
      uniqueArtists: artistCount,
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
    final start = DateTime(year, 1, 1).millisecondsSinceEpoch;
    final end = DateTime(year + 1, 1, 1).millisecondsSinceEpoch;

    // Total listening time
    final totalDurationMs = await _repository.getTotalListeningTime(start, end);
    final totalMinutes = ((totalDurationMs ?? 0) / 60000).round();

    // Top track
    final topTrackData = await _repository.getTopTrackOfYear(start, end);
    final topTrackId = topTrackData.isNotEmpty
        ? topTrackData.first['id'] as String
        : '';

    // Top artist
    final topArtistData = await _repository.getTopArtistOfYear(start, end);
    final topArtist = topArtistData.isNotEmpty
        ? topArtistData.first['artist'] as String
        : '';

    // Top genre
    final topGenreData = await _repository.getTopGenreOfYear(start, end);
    final topGenre = topGenreData.isNotEmpty
        ? topGenreData.first['genre'] as String
        : '';

    // Total unique tracks
    final totalTracks = await _repository.getUniqueTrackCount(start, end);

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
    final start = DateTime(year, 1, 1).millisecondsSinceEpoch;
    final end = DateTime(year + 1, 1, 1).millisecondsSinceEpoch;

    // Get all days with listening activity
    final days = await _repository.getActiveDays(start, end);

    if (days.isEmpty) return 0;
    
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
    final insights = <String, dynamic>{};

    // Peak listening month
    final peakMonthData = await _repository.getPeakMonth(start, end);

    if (peakMonthData.isNotEmpty) {
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      insights['peakMonth'] = months[peakMonthData.first['month'] as int];
    }

    // Weekend vs weekday listening
    final weekendVsWeekday = await _repository.getWeekendVsWeekday(start, end);

    if (weekendVsWeekday != null) {
      final weekend = weekendVsWeekday['weekend'] as int? ?? 0;
      final weekday = weekendVsWeekday['weekday'] as int? ?? 0;
      insights['weekendRatio'] = weekend / (weekend + weekday);
    }

    // Average session length
    final avgMs = await _repository.getAvgSessionLength(start, end);

    if (avgMs != null) {
      insights['avgSessionMinutes'] = (avgMs / 60000).round();
    }

    // Most active hour
    final peakHourData = await _repository.getPeakHour(start, end);

    if (peakHourData.isNotEmpty) {
      insights['peakHour'] = '${peakHourData.first['hour']}:00';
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

    final genreData = await _repository.getGenreData(start, end);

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
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final start = DateTime(yesterday.year, yesterday.month, yesterday.day).millisecondsSinceEpoch;
    final end = start + 86400000;

    // Calculate daily stats
    final stats = await getStats(
      startDate: DateTime.fromMillisecondsSinceEpoch(start),
      endDate: DateTime.fromMillisecondsSinceEpoch(end),
    );

    // Store aggregated data
    await _repository.saveDailyStats(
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
    );
  }

  /// Get listening trends over time
  Future<List<Map<String, dynamic>>> getTrends({
    required DateTime start,
    required DateTime end,
    String granularity = 'daily', // daily, weekly, monthly
  }) async {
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

    final data = await _repository.getTrendData(groupBy, startMs, endMs);

    return data.map((row) => {
      'date': DateTime.fromMillisecondsSinceEpoch((row['period'] as int) * interval).toIso8601String(),
      'plays': row['plays'],
      'durationMinutes': ((row['duration'] as int? ?? 0) / 60000).round(),
    }).toList();
  }
}

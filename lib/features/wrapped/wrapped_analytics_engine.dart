import 'dart:convert';
import '../../core/database/database_service.dart';
import '../../utils/logger.dart';

/// Full yearly analytics snapshot — "Mudoo Wrapped".
class WrappedSnapshot {
  final int year;
  final DateTime generatedAt;

  // Listening stats
  final int totalMinutesListened;
  final int totalTracksPlayed;
  final int uniqueArtistsDiscovered;
  final int uniqueAlbumsPlayed;

  // Top charts
  final List<RankedEntry> topSongs;       // up to 10
  final List<RankedEntry> topArtists;     // up to 10
  final List<RankedEntry> topGenres;      // up to 5
  final List<RankedEntry> topAlbums;      // up to 5

  // Listening patterns
  final Map<String, int> listeningByHour;   // hour(0-23) → minutes
  final Map<String, int> listeningByDay;    // "Mon".."Sun" → minutes
  final Map<String, int> listeningByMonth;  // "Jan".."Dec" → minutes

  // Mood patterns (derived from genre/BPM tendencies)
  final String dominantMood;
  final String personalityTag;   // "Night Owl", "Morning Groover", etc.

  // Skip analysis
  final double skipRate;
  final int longestListeningStreak; // days in a row

  const WrappedSnapshot({
    required this.year,
    required this.generatedAt,
    required this.totalMinutesListened,
    required this.totalTracksPlayed,
    required this.uniqueArtistsDiscovered,
    required this.uniqueAlbumsPlayed,
    required this.topSongs,
    required this.topArtists,
    required this.topGenres,
    required this.topAlbums,
    required this.listeningByHour,
    required this.listeningByDay,
    required this.listeningByMonth,
    required this.dominantMood,
    required this.personalityTag,
    required this.skipRate,
    required this.longestListeningStreak,
  });

  Map<String, dynamic> toJson() => {
    'year': year,
    'generatedAt': generatedAt.toIso8601String(),
    'totalMinutesListened': totalMinutesListened,
    'totalTracksPlayed': totalTracksPlayed,
    'uniqueArtistsDiscovered': uniqueArtistsDiscovered,
    'uniqueAlbumsPlayed': uniqueAlbumsPlayed,
    'topSongs': topSongs.map((e) => e.toJson()).toList(),
    'topArtists': topArtists.map((e) => e.toJson()).toList(),
    'topGenres': topGenres.map((e) => e.toJson()).toList(),
    'topAlbums': topAlbums.map((e) => e.toJson()).toList(),
    'listeningByHour': listeningByHour,
    'listeningByDay': listeningByDay,
    'listeningByMonth': listeningByMonth,
    'dominantMood': dominantMood,
    'personalityTag': personalityTag,
    'skipRate': skipRate,
    'longestListeningStreak': longestListeningStreak,
  };

  factory WrappedSnapshot.fromJson(Map<String, dynamic> j) => WrappedSnapshot(
    year: j['year'] as int,
    generatedAt: DateTime.parse(j['generatedAt'] as String),
    totalMinutesListened: j['totalMinutesListened'] as int,
    totalTracksPlayed: j['totalTracksPlayed'] as int,
    uniqueArtistsDiscovered: j['uniqueArtistsDiscovered'] as int,
    uniqueAlbumsPlayed: j['uniqueAlbumsPlayed'] as int,
    topSongs: (j['topSongs'] as List).map((e) => RankedEntry.fromJson(e as Map<String, dynamic>)).toList(),
    topArtists: (j['topArtists'] as List).map((e) => RankedEntry.fromJson(e as Map<String, dynamic>)).toList(),
    topGenres: (j['topGenres'] as List).map((e) => RankedEntry.fromJson(e as Map<String, dynamic>)).toList(),
    topAlbums: (j['topAlbums'] as List).map((e) => RankedEntry.fromJson(e as Map<String, dynamic>)).toList(),
    listeningByHour: Map<String, int>.from(j['listeningByHour'] as Map),
    listeningByDay: Map<String, int>.from(j['listeningByDay'] as Map),
    listeningByMonth: Map<String, int>.from(j['listeningByMonth'] as Map),
    dominantMood: j['dominantMood'] as String,
    personalityTag: j['personalityTag'] as String,
    skipRate: (j['skipRate'] as num).toDouble(),
    longestListeningStreak: j['longestListeningStreak'] as int,
  );
}

class RankedEntry {
  final String id;
  final String name;
  final int playCount;
  final int minutesListened;

  const RankedEntry({
    required this.id,
    required this.name,
    required this.playCount,
    required this.minutesListened,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'playCount': playCount,
    'minutesListened': minutesListened,
  };

  factory RankedEntry.fromJson(Map<String, dynamic> j) => RankedEntry(
    id: j['id'] as String,
    name: j['name'] as String,
    playCount: j['playCount'] as int,
    minutesListened: j['minutesListened'] as int,
  );
}

/// Computes the yearly "Mudoo Wrapped" snapshot entirely from local SQLite data.
///
/// Data source: [listening_history] table (existing in DB v1).
/// No server required. No tracking. Fully private.
class WrappedAnalyticsEngine {
  final MudooDatabase _db;

  WrappedAnalyticsEngine({MudooDatabase? db}) : _db = db ?? MudooDatabase();

  // ── Generate ───────────────────────────────────────────────

  /// Generate a wrapped snapshot for [year] (defaults to current year).
  /// Returns cached result if it exists and [forceRegenerate] is false.
  Future<WrappedSnapshot> generate({
    int? year,
    bool forceRegenerate = false,
  }) async {
    final targetYear = year ?? DateTime.now().year;

    if (!forceRegenerate) {
      final cached = await _loadCached(targetYear);
      if (cached != null) {
        Logger.debug('WrappedEngine: serving cached snapshot for $targetYear');
        return cached;
      }
    }

    Logger.info('WrappedEngine: computing wrapped for $targetYear...');
    final sw = Stopwatch()..start();

    final snapshot = await _compute(targetYear);
    await _persist(snapshot);

    sw.stop();
    Logger.info('WrappedEngine: done in ${sw.elapsedMilliseconds}ms');
    return snapshot;
  }

  Future<WrappedSnapshot> _compute(int year) async {
    final yearStart = DateTime(year).millisecondsSinceEpoch;
    final yearEnd   = DateTime(year + 1).millisecondsSinceEpoch;

    final history = await _db.query(
      'listening_history',
      where: 'played_at >= ? AND played_at < ?',
      whereArgs: [yearStart, yearEnd],
    );

    if (history.isEmpty) {
      return _emptySnapshot(year);
    }

    // Aggregate plays by song / artist / genre
    final songPlays  = <String, int>{};
    final songMins   = <String, int>{};
    final songTitles = <String, String>{};
    final artistPlays = <String, int>{};
    final artistMins  = <String, int>{};
    final genrePlays  = <String, int>{};
    final albumPlays  = <String, int>{};
    final hourMins    = <String, int>{};
    final dayMins     = <String, int>{};
    final monthMins   = <String, int>{};

    int totalMinutes = 0;
    int totalPlays = 0;
    int skipCount = 0;

    // For streak: date → played
    final datesPlayed = <String>{};

    for (final row in history) {
      final songId    = row['track_id'] as String? ?? '';
      final title     = row['song_title'] as String? ?? songId;
      final artist    = row['artist'] as String? ?? 'Unknown';
      final durationMs = row['duration_listened_ms'] as int? ?? 0;
      final durationS = durationMs ~/ 1000;
      final ts        = row['played_at'] as int;
      final dt        = DateTime.fromMillisecondsSinceEpoch(ts);
      final mins      = durationS ~/ 60;
      final dateStr   = '${dt.year}-${dt.month}-${dt.day}';
      final hourKey   = '${dt.hour}';
      final dayKey    = _dayName(dt.weekday);
      final monthKey  = _monthName(dt.month);

      // Skip detection: < 30 seconds play = likely skipped
      if (durationS < 30) skipCount++;

      songPlays[songId] = (songPlays[songId] ?? 0) + 1;
      songMins[songId] = (songMins[songId] ?? 0) + mins;
      songTitles[songId] = title;

      artistPlays[artist] = (artistPlays[artist] ?? 0) + 1;
      artistMins[artist] = (artistMins[artist] ?? 0) + mins;

      hourMins[hourKey] = (hourMins[hourKey] ?? 0) + mins;
      dayMins[dayKey] = (dayMins[dayKey] ?? 0) + mins;
      monthMins[monthKey] = (monthMins[monthKey] ?? 0) + mins;

      totalMinutes += mins;
      totalPlays++;
      datesPlayed.add(dateStr);
    }

    // Build ranked lists
    final topSongs = _topEntries(songPlays, songMins, songTitles, limit: 10);
    final topArtists = _topEntries(artistPlays, artistMins, {}, limit: 10);

    // Genres from genre field in history (if available)
    final topGenres = _topEntries(genrePlays, {}, {}, limit: 5);
    final topAlbums = _topEntries(albumPlays, {}, {}, limit: 5);

    // Listening personality
    final dominantHour = _maxKey(hourMins);
    final dominantMood = _inferMood(topGenres);
    final personalityTag = _inferPersonality(
      int.tryParse(dominantHour) ?? 12,
      totalMinutes,
    );

    final skipRate = totalPlays > 0 ? skipCount / totalPlays : 0.0;
    final streak = _computeStreak(datesPlayed, year);

    return WrappedSnapshot(
      year: year,
      generatedAt: DateTime.now(),
      totalMinutesListened: totalMinutes,
      totalTracksPlayed: totalPlays,
      uniqueArtistsDiscovered: artistPlays.length,
      uniqueAlbumsPlayed: albumPlays.length,
      topSongs: topSongs,
      topArtists: topArtists,
      topGenres: topGenres,
      topAlbums: topAlbums,
      listeningByHour: hourMins,
      listeningByDay: dayMins,
      listeningByMonth: monthMins,
      dominantMood: dominantMood,
      personalityTag: personalityTag,
      skipRate: skipRate,
      longestListeningStreak: streak,
    );
  }

  // ── Helpers ────────────────────────────────────────────────

  List<RankedEntry> _topEntries(
    Map<String, int> plays,
    Map<String, int> mins,
    Map<String, String> names,
    {required int limit}
  ) {
    final sorted = plays.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(limit).map((e) => RankedEntry(
      id: e.key,
      name: names[e.key] ?? e.key,
      playCount: e.value,
      minutesListened: mins[e.key] ?? 0,
    )).toList();
  }

  String _maxKey(Map<String, int> map) {
    if (map.isEmpty) return '12';
    return map.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  String _inferMood(List<RankedEntry> genres) {
    if (genres.isEmpty) return 'Mixed';
    final top = genres.first.name.toLowerCase();
    if (top.contains('hip') || top.contains('rap')) return 'Energetic';
    if (top.contains('classic') || top.contains('jazz')) return 'Calm';
    if (top.contains('pop')) return 'Upbeat';
    if (top.contains('ambient') || top.contains('lofi')) return 'Focus';
    if (top.contains('rock') || top.contains('metal')) return 'Intense';
    return 'Varied';
  }

  String _inferPersonality(int peakHour, int totalMinutes) {
    if (peakHour >= 22 || peakHour < 4) return 'Night Owl 🦉';
    if (peakHour >= 5 && peakHour < 9) return 'Morning Groover ☀️';
    if (totalMinutes > 6000) return 'Music Addict 🎶';
    if (totalMinutes > 3000) return 'Daily Listener 🎧';
    return 'Casual Listener';
  }

  int _computeStreak(Set<String> dates, int year) {
    if (dates.isEmpty) return 0;
    int maxStreak = 1, current = 1;
    final sorted = dates.toList()..sort();
    for (int i = 1; i < sorted.length; i++) {
      final prev = DateTime.parse(sorted[i - 1]);
      final curr = DateTime.parse(sorted[i]);
      if (curr.difference(prev).inDays == 1) {
        current++;
        if (current > maxStreak) maxStreak = current;
      } else {
        current = 1;
      }
    }
    return maxStreak;
  }

  static String _dayName(int weekday) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[(weekday - 1).clamp(0, 6)];
  }

  static String _monthName(int month) {
    const names = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return names[(month - 1).clamp(0, 11)];
  }

  // ── Persistence ────────────────────────────────────────────

  Future<void> _persist(WrappedSnapshot snapshot) async {
    await _db.insert('wrapped_snapshots', {
      'year': snapshot.year,
      'data_json': jsonEncode(snapshot.toJson()),
      'generated_at': snapshot.generatedAt.millisecondsSinceEpoch,
    });
  }

  Future<WrappedSnapshot?> _loadCached(int year) async {
    final rows = await _db.query(
      'wrapped_snapshots',
      where: 'year = ?',
      whereArgs: [year],
    );
    if (rows.isEmpty) return null;
    final json = jsonDecode(rows.first['data_json'] as String) as Map<String, dynamic>;
    return WrappedSnapshot.fromJson(json);
  }

  WrappedSnapshot _emptySnapshot(int year) => WrappedSnapshot(
    year: year,
    generatedAt: DateTime.now(),
    totalMinutesListened: 0,
    totalTracksPlayed: 0,
    uniqueArtistsDiscovered: 0,
    uniqueAlbumsPlayed: 0,
    topSongs: [],
    topArtists: [],
    topGenres: [],
    topAlbums: [],
    listeningByHour: {},
    listeningByDay: {},
    listeningByMonth: {},
    dominantMood: 'Unknown',
    personalityTag: 'New Listener',
    skipRate: 0.0,
    longestListeningStreak: 0,
  );
}

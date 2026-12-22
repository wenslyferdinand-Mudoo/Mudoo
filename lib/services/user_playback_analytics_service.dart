// cspell:disable
import 'dart:async';

import '../core/logger.dart';
import '../core/services/play_history_service.dart';
import '../models/audio_track.dart';
import 'dashboard_service.dart';

class UserTopGenreStat {
  final String name;
  final int plays;
  final int percent;

  const UserTopGenreStat({
    required this.name,
    required this.plays,
    required this.percent,
  });
}

class UserTopArtistStat {
  final String name;
  final int plays;

  const UserTopArtistStat({required this.name, required this.plays});
}

class UserTopTrackStat {
  final String trackId;
  final String title;
  final String artist;
  final int plays;

  const UserTopTrackStat({
    required this.trackId,
    required this.title,
    required this.artist,
    required this.plays,
  });
}

class UserPlaybackAnalyticsSnapshot {
  final int totalListeningMs;
  final int totalPlays;
  final int favoritesCount;
  final int listeningDays;
  final int uniqueArtistsCount;
  final int streakDays;
  final List<double> weeklyActivityLast7Days;
  final List<UserTopGenreStat> topGenres;
  final List<UserTopArtistStat> topArtists;
  final List<UserTopTrackStat> topTracks;

  const UserPlaybackAnalyticsSnapshot({
    required this.totalListeningMs,
    required this.totalPlays,
    required this.favoritesCount,
    required this.listeningDays,
    required this.uniqueArtistsCount,
    required this.streakDays,
    required this.weeklyActivityLast7Days,
    required this.topGenres,
    required this.topArtists,
    required this.topTracks,
  });

  static const empty = UserPlaybackAnalyticsSnapshot(
    totalListeningMs: 0,
    totalPlays: 0,
    favoritesCount: 0,
    listeningDays: 0,
    uniqueArtistsCount: 0,
    streakDays: 0,
    weeklyActivityLast7Days: [0, 0, 0, 0, 0, 0, 0],
    topGenres: [],
    topArtists: [],
    topTracks: [],
  );
}

class UserPlaybackAnalyticsService {
  static final UserPlaybackAnalyticsService _instance =
      UserPlaybackAnalyticsService._internal();
  factory UserPlaybackAnalyticsService() => _instance;
  UserPlaybackAnalyticsService._internal();

  final DashboardService _dashboard = DashboardService();
  final PlayHistoryService _history = PlayHistoryService();

  final StreamController<void> _changes = StreamController<void>.broadcast();
  Stream<void> get changes => _changes.stream;

  StreamSubscription<void>? _dashboardSub;
  StreamSubscription<void>? _historySub;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      await _history.initialize();
      await _dashboard.initialize();
      _dashboardSub = _dashboard.changes.listen((_) => _notifyChange());
      _historySub = _history.changes.listen((_) => _notifyChange());
      _initialized = true;
      _notifyChange();
    } catch (e) {
      Logger.error('UserPlaybackAnalyticsService.initialize: $e');
    }
  }

  UserPlaybackAnalyticsSnapshot snapshot({List<AudioTrack> tracks = const []}) {
    try {
      final mostPlayed = _history.getMostPlayed(
        limit: _history.uniqueTracksPlayed,
      );
      final favoriteIds = _history.favoriteTrackIds;
      final trackMap = {for (final track in tracks) track.id: track};

      final artistCounts = <String, int>{};
      final genreCounts = <String, int>{};
      final topTracks = <UserTopTrackStat>[];

      for (final stat in mostPlayed) {
        final track = trackMap[stat.trackId];
        final plays = stat.playCount;

        final title = track?.displayTitle ?? stat.trackId;
        final artist = (track?.artist ?? '').trim();
        final genre = (track?.genre ?? '').trim();

        topTracks.add(
          UserTopTrackStat(
            trackId: stat.trackId,
            title: title,
            artist: artist.isEmpty ? 'Unknown Artist' : artist,
            plays: plays,
          ),
        );

        if (artist.isNotEmpty &&
            artist.toLowerCase() != 'unknown artist') {
          artistCounts[artist] = (artistCounts[artist] ?? 0) + plays;
        }

        if (genre.isNotEmpty) {
          genreCounts[genre] = (genreCounts[genre] ?? 0) + plays;
        }
      }

      final totalGenrePlays = genreCounts.values.fold<int>(0, (a, b) => a + b);
      final sortedGenres = genreCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topGenres = sortedGenres.take(10).map((entry) {
        final percent = totalGenrePlays > 0
            ? ((entry.value / totalGenrePlays) * 100).round()
            : 0;
        return UserTopGenreStat(
          name: entry.key,
          plays: entry.value,
          percent: percent,
        );
      }).toList(growable: false);

      final sortedArtists = artistCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topArtists = sortedArtists
          .take(10)
          .map((entry) => UserTopArtistStat(name: entry.key, plays: entry.value))
          .toList(growable: false);

      final uniqueArtistsCount = artistCounts.keys.length;

      return UserPlaybackAnalyticsSnapshot(
        totalListeningMs: _dashboard.totalListeningMs,
        totalPlays: _history.totalPlayCount,
        favoritesCount: favoriteIds.length,
        listeningDays: _dashboard.activityDaysCount,
        uniqueArtistsCount: uniqueArtistsCount,
        streakDays: _dashboard.currentStreak,
        weeklyActivityLast7Days: _dashboard.weeklyActivityLast7Days,
        topGenres: topGenres,
        topArtists: topArtists,
        topTracks: topTracks.take(10).toList(growable: false),
      );
    } catch (e) {
      Logger.error('UserPlaybackAnalyticsService.snapshot: $e');
      return UserPlaybackAnalyticsSnapshot.empty;
    }
  }

  void _notifyChange() {
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<void> dispose() async {
    await _dashboardSub?.cancel();
    await _historySub?.cancel();
    _dashboardSub = null;
    _historySub = null;
    _initialized = false;
  }
}

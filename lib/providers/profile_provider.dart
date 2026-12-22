// cspell:disable
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/achievement_service.dart';
import '../models/user_model.dart';
import '../services/user_playback_analytics_service.dart';
import 'library_provider.dart';

/// ============================================================
/// PROFILE STATS DATA — Aggregated view for ProfileScreen
/// ============================================================
class ProfileStatsData {
  final int totalHours;
  final int totalPlays;
  final int favoritesCount;
  final int listeningDays;
  final int uniqueArtistsCount;
  final int streakDays;
  final List<double> weeklyActivityLast7Days;
  final List<UserTopGenreStat> topGenres;
  final List<UserTopArtistStat> topArtists;
  final List<UserTopTrackStat> topTracks;

  const ProfileStatsData({
    this.totalHours = 0,
    this.totalPlays = 0,
    this.favoritesCount = 0,
    this.listeningDays = 0,
    this.uniqueArtistsCount = 0,
    this.streakDays = 0,
    this.weeklyActivityLast7Days = const [0, 0, 0, 0, 0, 0, 0],
    this.topGenres = const [],
    this.topArtists = const [],
    this.topTracks = const [],
  });

  ProfileStatsData copyWith({
    int? totalHours,
    int? totalPlays,
    int? favoritesCount,
    int? listeningDays,
    int? uniqueArtistsCount,
    int? streakDays,
    List<double>? weeklyActivityLast7Days,
    List<UserTopGenreStat>? topGenres,
    List<UserTopArtistStat>? topArtists,
    List<UserTopTrackStat>? topTracks,
  }) => ProfileStatsData(
    totalHours: totalHours ?? this.totalHours,
    totalPlays: totalPlays ?? this.totalPlays,
    favoritesCount: favoritesCount ?? this.favoritesCount,
    listeningDays: listeningDays ?? this.listeningDays,
    uniqueArtistsCount: uniqueArtistsCount ?? this.uniqueArtistsCount,
    streakDays: streakDays ?? this.streakDays,
    weeklyActivityLast7Days:
        weeklyActivityLast7Days ?? this.weeklyActivityLast7Days,
    topGenres: topGenres ?? this.topGenres,
    topArtists: topArtists ?? this.topArtists,
    topTracks: topTracks ?? this.topTracks,
  );
}

/// Internal stream provider for real user playback analytics changes.
final _analyticsChangesProvider = StreamProvider<void>((ref) {
  final analytics = UserPlaybackAnalyticsService();
  analytics.initialize().ignore();
  return analytics.changes;
});

/// Internal stream provider for Achievement changes.
final _achievementChangesProvider = StreamProvider<List<Achievement>>((ref) {
  final achievements = AchievementService();
  achievements.initialize().ignore();
  return achievements.changes;
});

/// ============================================================
/// PROFILE STATS PROVIDER — Reactive aggregation
/// ============================================================
/// Watches UserPlaybackAnalyticsService + Achievement stream.
/// Returns latest real aggregated ProfileStatsData.
/// Also triggers Achievement evaluation when stats change.
/// ============================================================
final profileStatsProvider = Provider<ProfileStatsData>((ref) {
  // Watch streams to rebuild on any analytics or achievement change
  ref.watch(_analyticsChangesProvider);
  ref.watch(_achievementChangesProvider);

  final analytics = UserPlaybackAnalyticsService();
  final tracks = ref.watch(libraryTracksProvider);
  final snapshot = analytics.snapshot(tracks: tracks);

  // Trigger achievement evaluation (fire-and-forget; safe in provider build)
  AchievementService().evaluate().ignore();

  return ProfileStatsData(
    totalHours: snapshot.totalListeningMs ~/ 3600000,
    totalPlays: snapshot.totalPlays,
    favoritesCount: snapshot.favoritesCount,
    listeningDays: snapshot.listeningDays,
    uniqueArtistsCount: snapshot.uniqueArtistsCount,
    streakDays: snapshot.streakDays,
    weeklyActivityLast7Days: snapshot.weeklyActivityLast7Days,
    topGenres: snapshot.topGenres,
    topArtists: snapshot.topArtists,
    topTracks: snapshot.topTracks,
  );
});

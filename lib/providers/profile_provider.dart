// cspell:disable
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/dashboard_service.dart';
import '../core/services/play_history_service.dart';
import '../services/achievement_service.dart';
import '../models/user_model.dart';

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

  const ProfileStatsData({
    this.totalHours = 0,
    this.totalPlays = 0,
    this.favoritesCount = 0,
    this.listeningDays = 0,
    this.uniqueArtistsCount = 0,
    this.streakDays = 0,
    this.weeklyActivityLast7Days = const [0, 0, 0, 0, 0, 0, 0],
  });

  ProfileStatsData copyWith({
    int? totalHours,
    int? totalPlays,
    int? favoritesCount,
    int? listeningDays,
    int? uniqueArtistsCount,
    int? streakDays,
    List<double>? weeklyActivityLast7Days,
  }) => ProfileStatsData(
    totalHours: totalHours ?? this.totalHours,
    totalPlays: totalPlays ?? this.totalPlays,
    favoritesCount: favoritesCount ?? this.favoritesCount,
    listeningDays: listeningDays ?? this.listeningDays,
    uniqueArtistsCount: uniqueArtistsCount ?? this.uniqueArtistsCount,
    streakDays: streakDays ?? this.streakDays,
    weeklyActivityLast7Days:
        weeklyActivityLast7Days ?? this.weeklyActivityLast7Days,
  );
}

/// Internal stream provider for Dashboard changes.
final _dashboardChangesProvider = StreamProvider<void>((ref) {
  return DashboardService().changes;
});

/// Internal stream provider for PlayHistory changes.
final _playHistoryChangesProvider = StreamProvider<void>((ref) {
  return PlayHistoryService().changes;
});

/// Internal stream provider for Achievement changes.
final _achievementChangesProvider = StreamProvider<List<Achievement>>((ref) {
  return AchievementService().changes;
});

/// ============================================================
/// PROFILE STATS PROVIDER — Reactive aggregation
/// ============================================================
/// Watches Dashboard, PlayHistory, Achievement streams.
/// Returns latest aggregated ProfileStatsData.
/// Also triggers Achievement evaluation when stats change.
/// ============================================================
final profileStatsProvider = Provider<ProfileStatsData>((ref) {
  // Watch streams to rebuild on any change
  ref.watch(_dashboardChangesProvider);
  ref.watch(_playHistoryChangesProvider);
  ref.watch(_achievementChangesProvider);

  final dash = DashboardService();
  final hist = PlayHistoryService();

  // Trigger achievement evaluation (fire-and-forget; safe in provider build)
  AchievementService().evaluate().ignore();

  // Compute unique artists via PlayHistory (estimate: unique track count)
  // Real unique artists count would require scanning library; we approximate.
  final uniqueTracks = hist.uniqueTracksPlayed;

  return ProfileStatsData(
    totalHours: dash.totalListeningMs ~/ 3600000,
    totalPlays: hist.totalPlayCount,
    favoritesCount: hist.favoriteTrackIds.length,
    listeningDays: dash.activityDaysCount,
    uniqueArtistsCount: uniqueTracks,
    streakDays: dash.currentStreak,
    weeklyActivityLast7Days: dash.weeklyActivityLast7Days,
  );
});

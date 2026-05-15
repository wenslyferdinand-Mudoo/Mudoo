// cspell:disable
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/play_history_service.dart';
import '../services/dashboard_service.dart';

// ============================================================
// DASHBOARD PROVIDER — Reactive Riverpod layer
// ============================================================
// Assembles DashboardData from:
//   • DashboardService  — listening time, streak, sessions
//   • PlayHistoryService — total plays (existing SSOT)
//
// Rebuilds on:
//   • DashboardService.changes  (position ticks, play/pause)
//   • PlayHistoryService.changes (play recorded events)
// ============================================================

/// Bridge: DashboardService.changes → Riverpod stream.
final _dashboardStreamProvider = StreamProvider<void>((ref) {
  return DashboardService().changes;
});

/// Bridge: PlayHistoryService.changes → Riverpod stream.
/// NOTE: playHistoryStreamProvider is already declared in
/// quick_playlists_provider.dart — reuse it here by watching
/// PlayHistoryService().changes directly to avoid duplicate.
final _historyStreamProvider = StreamProvider<void>((ref) {
  return PlayHistoryService().changes;
});

/// Live DashboardData assembled from all stat sources.
final dashboardProvider = Provider<DashboardData>((ref) {
  // Subscribe to both change streams so we rebuild reactively
  ref.watch(_dashboardStreamProvider);
  ref.watch(_historyStreamProvider);

  final dash = DashboardService();

  return DashboardData(
    totalListeningMs: dash.totalListeningMs,
    totalPlays:       PlayHistoryService().totalPlayCount,
    currentStreak:    dash.currentStreak,
    sessionsCount:    dash.sessionsCount,
  );
});

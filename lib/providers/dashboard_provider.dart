// cspell:disable
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
    totalPlays: PlayHistoryService().totalPlayCount,
    currentStreak: dash.currentStreak,
    sessionsCount: dash.sessionsCount,
  );
});

class LibraryAiStatItem {
  final String name;
  final int count;

  const LibraryAiStatItem({required this.name, required this.count});

  factory LibraryAiStatItem.fromMap(Map<String, dynamic> map) {
    return LibraryAiStatItem(
      name: (map['name'] as String?)?.trim() ?? '',
      count: map['count'] as int? ?? 0,
    );
  }
}

class LibraryAiAnalysisData {
  final int trackCount;
  final int suspectedDuplicateGroups;
  final DateTime? generatedAt;
  final List<LibraryAiStatItem> topGenres;
  final List<LibraryAiStatItem> topLanguages;

  const LibraryAiAnalysisData({
    required this.trackCount,
    required this.suspectedDuplicateGroups,
    required this.generatedAt,
    required this.topGenres,
    required this.topLanguages,
  });

  static const empty = LibraryAiAnalysisData(
    trackCount: 0,
    suspectedDuplicateGroups: 0,
    generatedAt: null,
    topGenres: [],
    topLanguages: [],
  );

  bool get hasData =>
      trackCount > 0 || topGenres.isNotEmpty || topLanguages.isNotEmpty;

  String get topGenreLabel => topGenres.isEmpty ? '—' : topGenres.first.name;
  String get topLanguageLabel =>
      topLanguages.isEmpty ? '—' : topLanguages.first.name;

  factory LibraryAiAnalysisData.fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return empty;

    final topGenresRaw = decoded['topGenres'];
    final topLanguagesRaw = decoded['topLanguages'];

    return LibraryAiAnalysisData(
      trackCount: decoded['trackCount'] as int? ?? 0,
      suspectedDuplicateGroups:
          decoded['suspectedDuplicateGroups'] as int? ?? 0,
      generatedAt: DateTime.tryParse(decoded['generatedAt'] as String? ?? ''),
      topGenres: topGenresRaw is List
          ? topGenresRaw
                .whereType<Map<String, dynamic>>()
                .map(LibraryAiStatItem.fromMap)
                .where((item) => item.name.isNotEmpty)
                .toList(growable: false)
          : const [],
      topLanguages: topLanguagesRaw is List
          ? topLanguagesRaw
                .whereType<Map<String, dynamic>>()
                .map(LibraryAiStatItem.fromMap)
                .where((item) => item.name.isNotEmpty)
                .toList(growable: false)
          : const [],
    );
  }
}

final libraryAiAnalysisProvider =
    FutureProvider.family<LibraryAiAnalysisData, int>((ref, refreshSeed) async {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('library_ai_analysis_v1');
      if (raw == null || raw.isEmpty) return LibraryAiAnalysisData.empty;

      try {
        return LibraryAiAnalysisData.fromJsonString(raw);
      } catch (_) {
        return LibraryAiAnalysisData.empty;
      }
    });

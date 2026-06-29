// cspell:disable
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/play_history_service.dart';
import '../models/audio_track.dart';
import '../providers/library_provider.dart';
import '../providers/playlist_provider.dart';
import '../models/playlist_model.dart';

// ============================================================
// QUICK PLAYLISTS PROVIDER
// ============================================================
// All 5 quick playlist types + user playlists, computed
// reactively. Rebuilds on:
//   • Library scan / track changes   (libraryProvider)
//   • Play event / favorite toggle   (playHistoryStreamProvider)
//   • User playlist mutation         (playlistProvider)
// ============================================================

/// Bridge: translates PlayHistoryService.changes → Riverpod stream.
final playHistoryStreamProvider = StreamProvider<void>((ref) {
  return PlayHistoryService().changes;
});

// ── Data model ───────────────────────────────────────────────

class QuickPlaylistsData {
  final List<AudioTrack> recentlyAdded;
  final List<AudioTrack> neverPlayed;
  final List<AudioTrack> longTracks;
  final List<AudioTrack> favorites;
  final List<AudioTrack> topTracks;
  final List<AudioTrack> recentlyPlayed;
  final List<Playlist> userPlaylists;

  const QuickPlaylistsData({
    required this.recentlyAdded,
    required this.neverPlayed,
    required this.longTracks,
    required this.favorites,
    required this.topTracks,
    required this.recentlyPlayed,
    required this.userPlaylists,
  });

  static const empty = QuickPlaylistsData(
    recentlyAdded: [],
    neverPlayed: [],
    longTracks: [],
    favorites: [],
    topTracks: [],
    recentlyPlayed: [],
    userPlaylists: [],
  );
}

// ── Main reactive provider ────────────────────────────────────

/// Pre-computed quick playlists. Zero inline sorting in build().
/// Re-evaluated only when library or history state changes.
final quickPlaylistsProvider = Provider<QuickPlaylistsData>((ref) {
  final tracks = ref.watch(libraryProvider).tracks;
  final userPlaylists = ref.watch(playlistProvider);

  // Subscribe to history changes so we rebuild on play/fav events
  ref.watch(playHistoryStreamProvider);

  if (tracks.isEmpty) {
    return QuickPlaylistsData(
      recentlyAdded: const [],
      neverPlayed: const [],
      longTracks: const [],
      favorites: const [],
      topTracks: const [],
      recentlyPlayed: const [],
      userPlaylists: userPlaylists,
    );
  }

  final history = PlayHistoryService();
  final trackById = <String, AudioTrack>{
    for (final t in tracks) t.id: t,
  };

  // ── Recently Added — sort by lastModified DESC, take 30 ───
  final recentlyAdded = [...tracks]
    ..sort(
      (a, b) => (b.lastModified ?? DateTime(0)).compareTo(
        a.lastModified ?? DateTime(0),
      ),
    );

  // ── Never Played ──────────────────────────────────────────
  final neverPlayed = tracks
      .where((t) => history.getPlayCount(t.id) == 0)
      .toList();

  // ── Long Tracks (≥ 5 min = 300 000 ms) ───────────────────
  final longTracks = tracks
      .where((t) => t.durationMs >= 300000)
      .toList();

  // ── Favorites ─────────────────────────────────────────────
  final favIds = history.favoriteTrackIds.toSet();
  final favorites = tracks.where((t) => favIds.contains(t.id)).toList();

  // ── Top Tracks — most played, take 30 ────────────────────
  final mostPlayed = history.getMostPlayed(limit: 30);
  final topTracks = mostPlayed
      .map((s) => trackById[s.trackId])
      .whereType<AudioTrack>()
      .toList();

  // ── Recently Played — from history IDs, take 30 ──────────
  final recentlyPlayed = history.recentTrackIds
      .map((id) => trackById[id])
      .whereType<AudioTrack>()
      .take(30)
      .toList();

  return QuickPlaylistsData(
    recentlyAdded: recentlyAdded.take(30).toList(),
    neverPlayed: neverPlayed,
    longTracks: longTracks,
    favorites: favorites,
    topTracks: topTracks,
    recentlyPlayed: recentlyPlayed,
    userPlaylists: userPlaylists,
  );
});

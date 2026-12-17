// cspell:disable
import '../../models/playlist_model.dart';
import '../../models/audio_track.dart';

/// ============================================================
/// I PLAYLIST REPOSITORY — Playlist CRUD contract
/// Implementations: data/repositories/playlist_repository_impl.dart
/// ============================================================
abstract class IPlaylistRepository {
  // ── Read ──────────────────────────────────────────────────
  Future<List<Playlist>> getPlaylists();
  Future<Playlist?> getPlaylistById(String id);
  Future<List<AudioTrack>> getTracksForPlaylist(String playlistId);

  // ── Write ─────────────────────────────────────────────────
  Future<void> createPlaylist(Playlist playlist);
  Future<void> updatePlaylist(Playlist playlist);
  Future<void> deletePlaylist(String id);

  // ── Track Management ──────────────────────────────────────
  Future<void> addTrackToPlaylist(String playlistId, AudioTrack track);
  Future<void> removeTrackFromPlaylist(String playlistId, String trackId);
  Future<void> reorderTracks(String playlistId, int oldIndex, int newIndex);

  // ── Reactive ──────────────────────────────────────────────
  Stream<List<Playlist>> get playlistsStream;
}

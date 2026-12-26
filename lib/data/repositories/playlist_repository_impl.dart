// cspell:disable
import 'dart:async';
import '../../domain/repositories_interfaces/i_playlist_repository.dart';
import '../../models/playlist_model.dart';
import '../../models/audio_track.dart';
import '../../core/services/playlist_service.dart';

/// ============================================================
/// PLAYLIST REPOSITORY IMPL — DEPRECATED, zero live consumers.
///
/// Wraps the legacy SharedPreferences-backed PlaylistService.
/// Dead chain verified: no instantiation anywhere in lib/ or test/;
/// the only consumer candidate (GetPlaylistsUseCase) is itself
/// never instantiated. Kept compilable — not deleted — until the
/// dead-code removal pass (lot F) with documented verification.
/// ============================================================
@Deprecated(
  'Dead code preserved for audit trail — canonical path is '
  'features/playlist/repositories/playlist_repository.dart',
)
class PlaylistRepositoryImpl implements IPlaylistRepository {
  PlaylistRepositoryImpl();

  final _updateController = StreamController<List<Playlist>>.broadcast();

  // ── Read ──────────────────────────────────────────────────
  @override
  Future<List<Playlist>> getPlaylists() => PlaylistService.loadAll();

  @override
  Future<Playlist?> getPlaylistById(String id) async {
    final all = await getPlaylists();
    try {
      return all.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<AudioTrack>> getTracksForPlaylist(String playlistId) async {
    final pl = await getPlaylistById(playlistId);
    return pl?.tracks ?? [];
  }

  // ── Write ─────────────────────────────────────────────────
  @override
  Future<void> createPlaylist(Playlist playlist) async {
    await PlaylistService.create(
      playlist.name,
      description: playlist.description,
    );
    _emitUpdate();
  }

  @override
  Future<void> updatePlaylist(Playlist playlist) async {
    await PlaylistService.rename(
      playlist.id,
      playlist.name,
      description: playlist.description,
    );
    _emitUpdate();
  }

  @override
  Future<void> deletePlaylist(String id) async {
    await PlaylistService.delete(id);
    _emitUpdate();
  }

  // ── Track Management ──────────────────────────────────────
  @override
  Future<void> addTrackToPlaylist(String playlistId, AudioTrack track) async {
    await PlaylistService.addTrack(playlistId, track);
    _emitUpdate();
  }

  @override
  Future<void> removeTrackFromPlaylist(
    String playlistId,
    String trackId,
  ) async {
    await PlaylistService.removeTrack(playlistId, trackId);
    _emitUpdate();
  }

  @override
  Future<void> reorderTracks(
    String playlistId,
    int oldIndex,
    int newIndex,
  ) async {
    await PlaylistService.reorder(playlistId, oldIndex, newIndex);
    _emitUpdate();
  }

  // ── Reactive ──────────────────────────────────────────────
  @override
  Stream<List<Playlist>> get playlistsStream => _updateController.stream;

  // ── Helpers ───────────────────────────────────────────────
  void _emitUpdate() {
    getPlaylists().then((playlists) {
      if (!_updateController.isClosed) {
        _updateController.add(playlists);
      }
    });
  }

  void dispose() => _updateController.close();
}

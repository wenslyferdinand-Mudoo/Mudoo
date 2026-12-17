import '../../../models/playlist_model.dart';
import '../../../models/audio_track.dart';
import '../repositories/playlist_repository.dart';
import '../../smart_playlist/smart_playlist_engine.dart';
import '../../../utils/logger.dart';

/// Complete offline playlist management service.
///
/// Features:
///   - Manual playlists (create, edit, reorder, delete)
///   - Smart playlists via SmartPlaylistEngine
///   - Persistence via PlaylistRepository (SQLite)
class PlaylistService {
  final PlaylistRepository _repository;
  final SmartPlaylistEngine _smartEngine;

  PlaylistService({
    PlaylistRepository? repository,
    SmartPlaylistEngine? smartEngine,
  })  : _repository = repository ?? PlaylistRepository(),
        _smartEngine = smartEngine ?? SmartPlaylistEngine();

  // ─── CRUD ───────────────────────────────────────────────────

  Future<Playlist> create({
    required String name,
    String? description,
    PlaylistType type = PlaylistType.manual,
    List<AudioTrack> tracks = const [],
  }) async {
    final now = DateTime.now();
    final playlist = Playlist(
      id: 'pl_${now.millisecondsSinceEpoch}',
      name: name,
      description: description,
      type: type,
      tracks: tracks,
      trackCount: tracks.length,
      durationMs: tracks.fold(0, (sum, t) => sum + t.durationMs),
      createdAt: now,
      updatedAt: now,
    );
    await _repository.insert(playlist);

    // If tracks provided, link them
    for (int i = 0; i < tracks.length; i++) {
      await _repository.addTrack(playlist.id, tracks[i].id, i);
    }

    Logger.info('PlaylistService: created "$name"');
    return playlist;
  }

  Future<List<Playlist>> getAll() async {
    return await _repository.getAll();
  }

  Future<Playlist?> getById(String id) async {
    return await _repository.getById(id);
  }

  Future<void> update(Playlist playlist) async {
    await _repository.update(playlist.copyWith(updatedAt: DateTime.now()));
  }

  Future<void> delete(String id) async {
    await _repository.delete(id);
    Logger.info('PlaylistService: deleted $id');
  }

  Future<void> rename(String id, String newName, {String? description}) async {
    final pl = await getById(id);
    if (pl == null) return;
    await update(pl.copyWith(name: newName, description: description));
  }

  // ─── Track management ───────────────────────────────────────

  Future<Playlist?> addTrack(String playlistId, AudioTrack track) async {
    final pl = await getById(playlistId);
    if (pl == null) return null;
    if (pl.hasTrack(track.id)) return pl;

    await _repository.addTrack(playlistId, track.id, pl.trackCount);
    return await getById(playlistId);
  }

  Future<Playlist?> removeTrack(String playlistId, String trackId) async {
    final pl = await getById(playlistId);
    if (pl == null) return null;

    await _repository.removeTrack(playlistId, trackId);
    return await getById(playlistId);
  }

  Future<Playlist?> reorderTracks(String playlistId, int oldIndex, int newIndex) async {
    final pl = await getById(playlistId);
    if (pl == null) return null;

    final updatedPl = pl.reorder(oldIndex, newIndex);
    await _repository.reorderTracks(playlistId, updatedPl.tracks.map((t) => t.id).toList());

    return updatedPl;
  }

  // ─── Smart playlists ────────────────────────────────────────

  /// Refresh all smart playlists
  Future<void> refreshSmartPlaylists(List<AudioTrack> library) async {
    // Generate system smart playlists
    final smartPlaylists = await _smartEngine.generateSystemPlaylists(library);

    for (final sp in smartPlaylists) {
      // Map Playlist model to repository updates
      // We identify system playlists by ID or type
      final existing = await getById(sp.id);
      if (existing == null) {
        // Map the model and insert
        await _repository.insert(sp);
      } else {
        await _repository.update(sp.copyWith(createdAt: existing.createdAt));
      }

      // Update tracks
      await _repository.clearTracks(sp.id);
      for (int i = 0; i < sp.tracks.length; i++) {
        await _repository.addTrack(sp.id, sp.tracks[i].id, i);
      }
    }
  }

  /// Initialize default smart playlists if they don't exist
  Future<void> ensureDefaultPlaylists() async {
    // This could be called on app start
    // Logic could be added here if needed to seed specific ones
  }
}

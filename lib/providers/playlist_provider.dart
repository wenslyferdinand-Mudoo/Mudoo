import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/playlist_model.dart';
import '../models/audio_track.dart';
import '../features/playlist/services/playlist_service.dart';

/// Riverpod StateNotifier pour la gestion des playlists utilisateur Mudoo.
/// Utilise le nouveau PlaylistService refactorisé.
class PlaylistNotifier extends StateNotifier<List<Playlist>> {
  final PlaylistService _service;

  PlaylistNotifier({PlaylistService? service})
      : _service = service ?? PlaylistService(),
        super([]) {
    _load();
  }

  Future<void> _load() async {
    state = await _service.getAll();
  }

  Future<void> refresh() async => _load();

  Future<void> create(String name, {String? description}) async {
    await _service.create(name: name, description: description);
    await _load();
  }

  Future<void> delete(String id) async {
    await _service.delete(id);
    state = state.where((p) => p.id != id).toList();
  }

  Future<void> rename(
    String id,
    String newName, {
    String? description,
  }) async {
    await _service.rename(id, newName, description: description);
    await _load();
  }

  Future<void> addTrack(String playlistId, AudioTrack track) async {
    await _service.addTrack(playlistId, track);
    await _load();
  }

  Future<void> removeTrack(String playlistId, String trackId) async {
    await _service.removeTrack(playlistId, trackId);
    await _load();
  }

  Future<void> reorder(String playlistId, int oldIndex, int newIndex) async {
    await _service.reorderTracks(playlistId, oldIndex, newIndex);
    await _load();
  }

  /// Refresh smart playlists with provided library
  Future<void> refreshSmartPlaylists(List<AudioTrack> library) async {
    await _service.refreshSmartPlaylists(library);
    await _load();
  }
}

final playlistProvider =
    StateNotifierProvider<PlaylistNotifier, List<Playlist>>(
  (ref) => PlaylistNotifier(),
);

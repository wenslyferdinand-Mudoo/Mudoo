import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/playlist_model.dart';
import '../models/audio_track.dart';
import '../core/services/playlist_service.dart';

/// Riverpod StateNotifier pour la gestion des playlists utilisateur.
class PlaylistNotifier extends StateNotifier<List<Playlist>> {
  final PlaylistService _service = PlaylistService();

  PlaylistNotifier() : super([]) {
    _load();
  }

  Future<void> _load() async {
    state = await _service.loadAll();
  }

  Future<void> refresh() async => _load();

  Future<void> create(String name, {String? description}) async {
    final p = await _service.create(name, description: description);
    state = [...state, p];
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
    await _service.reorder(playlistId, oldIndex, newIndex);
    await _load();
  }
}

final playlistProvider =
    StateNotifierProvider<PlaylistNotifier, List<Playlist>>(
      (ref) => PlaylistNotifier(),
    );

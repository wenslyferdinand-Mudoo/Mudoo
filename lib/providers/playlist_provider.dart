import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/playlist_model.dart';
import '../models/audio_track.dart';
import '../core/services/playlist_service.dart';

/// Riverpod StateNotifier pour la gestion des playlists utilisateur.
class PlaylistNotifier extends StateNotifier<List<Playlist>> {
  PlaylistNotifier() : super([]) {
    _load();
  }

  Future<void> _load() async {
    state = await PlaylistService.loadAll();
  }

  Future<void> refresh() async => _load();

  Future<void> create(String name, {String? description}) async {
    final p = await PlaylistService.create(name, description: description);
    state = [...state, p];
  }

  Future<void> delete(String id) async {
    await PlaylistService.delete(id);
    state = state.where((p) => p.id != id).toList();
  }

  Future<void> rename(
    String id,
    String newName, {
    String? description,
  }) async {
    await PlaylistService.rename(id, newName, description: description);
    await _load();
  }

  Future<void> addTrack(String playlistId, AudioTrack track) async {
    await PlaylistService.addTrack(playlistId, track);
    await _load();
  }

  Future<void> removeTrack(String playlistId, String trackId) async {
    await PlaylistService.removeTrack(playlistId, trackId);
    await _load();
  }

  Future<void> reorder(String playlistId, int oldIndex, int newIndex) async {
    await PlaylistService.reorder(playlistId, oldIndex, newIndex);
    await _load();
  }
}

final playlistProvider =
    StateNotifierProvider<PlaylistNotifier, List<Playlist>>(
      (ref) => PlaylistNotifier(),
    );

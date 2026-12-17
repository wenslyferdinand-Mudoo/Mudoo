// cspell:disable
import '../../../core/base/base_use_case.dart';
import '../../../domain/repositories_interfaces/i_playlist_repository.dart';
import '../../../models/playlist_model.dart';
import '../../../models/audio_track.dart';

/// ============================================================
/// GET PLAYLISTS USE CASE
/// ============================================================
class GetPlaylistsUseCase extends UseCaseNoParams<List<Playlist>> {
  final IPlaylistRepository _repository;

  GetPlaylistsUseCase(this._repository);

  @override
  Future<List<Playlist>> call() => _repository.getPlaylists();
}

/// ============================================================
/// GET PLAYLIST TRACKS USE CASE
/// ============================================================
class GetPlaylistTracksUseCase extends UseCase<List<AudioTrack>, String> {
  final IPlaylistRepository _repository;

  GetPlaylistTracksUseCase(this._repository);

  @override
  Future<List<AudioTrack>> call(String playlistId) =>
      _repository.getTracksForPlaylist(playlistId);
}

/// ============================================================
/// ADD TRACK TO PLAYLIST USE CASE
/// ============================================================
class AddTrackToPlaylistParams {
  final String playlistId;
  final AudioTrack track;
  const AddTrackToPlaylistParams({required this.playlistId, required this.track});
}

class AddTrackToPlaylistUseCase extends UseCase<void, AddTrackToPlaylistParams> {
  final IPlaylistRepository _repository;

  AddTrackToPlaylistUseCase(this._repository);

  @override
  Future<void> call(AddTrackToPlaylistParams params) =>
      _repository.addTrackToPlaylist(params.playlistId, params.track);
}

/// ============================================================
/// REMOVE TRACK FROM PLAYLIST USE CASE
/// ============================================================
class RemoveTrackParams {
  final String playlistId;
  final String trackId;
  const RemoveTrackParams({required this.playlistId, required this.trackId});
}

class RemoveTrackFromPlaylistUseCase extends UseCase<void, RemoveTrackParams> {
  final IPlaylistRepository _repository;

  RemoveTrackFromPlaylistUseCase(this._repository);

  @override
  Future<void> call(RemoveTrackParams params) =>
      _repository.removeTrackFromPlaylist(params.playlistId, params.trackId);
}

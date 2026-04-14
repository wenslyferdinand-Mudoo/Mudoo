// cspell:disable
import '../../../core/base/base_use_case.dart';
import '../../../domain/repositories_interfaces/i_library_repository.dart';
import '../../../models/audio_track.dart';

/// ============================================================
/// SEARCH TRACKS USE CASE
/// ============================================================
class SearchTracksUseCase extends UseCase<List<AudioTrack>, String> {
  final ILibraryRepository _repository;

  SearchTracksUseCase(this._repository);

  @override
  Future<List<AudioTrack>> call(String query) =>
      _repository.searchTracks(query);
}

// cspell:disable
import '../../../core/base/base_use_case.dart';
import '../../../domain/repositories_interfaces/i_library_repository.dart';
import '../../../models/audio_track.dart';

/// ============================================================
/// GET ALL TRACKS USE CASE
/// ============================================================
class GetAllTracksParams {
  final bool forceRefresh;
  const GetAllTracksParams({this.forceRefresh = false});
}

class GetAllTracksUseCase extends UseCase<List<AudioTrack>, GetAllTracksParams> {
  final ILibraryRepository _repository;

  GetAllTracksUseCase(this._repository);

  @override
  Future<List<AudioTrack>> call(GetAllTracksParams params) =>
      _repository.getAllTracks(forceRefresh: params.forceRefresh);
}

/// ============================================================
/// SCAN LIBRARY USE CASE — returns count of found tracks
/// ============================================================
class ScanLibraryUseCase extends UseCaseNoParams<int> {
  final ILibraryRepository _repository;

  ScanLibraryUseCase(this._repository);

  @override
  Future<int> call() => _repository.scanLibrary();
}

/// ============================================================
/// GET TRACK BY ID USE CASE
/// ============================================================
class GetTrackByIdUseCase extends UseCase<AudioTrack?, String> {
  final ILibraryRepository _repository;

  GetTrackByIdUseCase(this._repository);

  @override
  Future<AudioTrack?> call(String id) => _repository.getTrackById(id);
}

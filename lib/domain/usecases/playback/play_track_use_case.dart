// cspell:disable
import '../../../core/base/base_use_case.dart';
import '../../../domain/repositories_interfaces/i_audio_repository.dart';
import '../../../models/track_entity.dart';

/// ============================================================
/// PLAY TRACK USE CASE
/// UI → PlayTrackUseCase(params) → IAudioRepository → UnifiedAudioService
/// ============================================================

class PlayTrackParams {
  final TrackEntity track;
  final List<TrackEntity>? queue;

  const PlayTrackParams({required this.track, this.queue});
}

class PlayTrackUseCase extends UseCase<void, PlayTrackParams> {
  final IAudioRepository _repository;

  PlayTrackUseCase(this._repository);

  @override
  Future<void> call(PlayTrackParams params) =>
      _repository.playTrack(params.track, queue: params.queue);
}

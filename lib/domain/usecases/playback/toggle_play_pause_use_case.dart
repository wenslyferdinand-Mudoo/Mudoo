// cspell:disable
import '../../../core/base/base_use_case.dart';
import '../../../domain/repositories_interfaces/i_audio_repository.dart';

/// ============================================================
/// TOGGLE PLAY/PAUSE USE CASE
/// ============================================================
class TogglePlayPauseUseCase extends UseCaseNoParams<void> {
  final IAudioRepository _repository;

  TogglePlayPauseUseCase(this._repository);

  @override
  Future<void> call() => _repository.togglePlayPause();
}

/// ============================================================
/// PAUSE USE CASE
/// ============================================================
class PauseUseCase extends UseCaseNoParams<void> {
  final IAudioRepository _repository;

  PauseUseCase(this._repository);

  @override
  Future<void> call() => _repository.pause();
}

/// ============================================================
/// NEXT TRACK USE CASE
/// ============================================================
class NextTrackUseCase extends UseCaseNoParams<void> {
  final IAudioRepository _repository;

  NextTrackUseCase(this._repository);

  @override
  Future<void> call() => _repository.next();
}

/// ============================================================
/// PREVIOUS TRACK USE CASE
/// ============================================================
class PreviousTrackUseCase extends UseCaseNoParams<void> {
  final IAudioRepository _repository;

  PreviousTrackUseCase(this._repository);

  @override
  Future<void> call() => _repository.previous();
}

/// ============================================================
/// SEEK USE CASE
/// ============================================================
class SeekUseCase extends UseCase<void, Duration> {
  final IAudioRepository _repository;

  SeekUseCase(this._repository);

  @override
  Future<void> call(Duration position) => _repository.seek(position);
}

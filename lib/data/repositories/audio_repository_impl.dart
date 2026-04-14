// cspell:disable
import '../../domain/repositories_interfaces/i_audio_repository.dart';
import '../../models/track_entity.dart';
import '../../services/unified_audio_service.dart';

/// ============================================================
/// AUDIO REPOSITORY IMPL — wraps UnifiedAudioService
/// SSOT for all playback operations.
/// ============================================================
class AudioRepositoryImpl implements IAudioRepository {
  AudioRepositoryImpl();

  UnifiedAudioService get _svc => UnifiedAudioService.instance;

  // ── Playback Control ──────────────────────────────────────
  @override
  Future<void> playTrack(TrackEntity track, {List<TrackEntity>? queue}) =>
      _svc.playTrack(track, queue: queue);

  @override
  Future<void> play() => _svc.play();

  @override
  Future<void> pause() => _svc.pause();

  @override
  Future<void> togglePlayPause() => _svc.playPause();

  @override
  Future<void> stop() => _svc.stop();

  @override
  Future<void> next() => _svc.next();

  @override
  Future<void> previous() => _svc.previous();

  @override
  Future<void> seek(Duration position) => _svc.seek(position);

  @override
  Future<void> seekRelative(Duration offset) => _svc.seekToRelative(offset);

  // ── Queue Management ──────────────────────────────────────
  @override
  void setQueue(List<TrackEntity> tracks, {int initialIndex = 0}) =>
      _svc.setQueue(tracks, initialIndex: initialIndex);

  @override
  void addToQueue(TrackEntity track) => _svc.addToQueue(track);

  @override
  void addNext(TrackEntity track) => _svc.addNext(track);

  @override
  void removeFromQueue(int index) => _svc.removeFromQueue(index);

  @override
  void clearQueue() => _svc.clearQueue();

  // ── Settings ──────────────────────────────────────────────
  @override
  Future<void> setVolume(double volume) => _svc.setVolume(volume);

  @override
  Future<void> setSpeed(double speed) => _svc.setSpeed(speed);

  @override
  void toggleShuffle() => _svc.toggleShuffle();

  @override
  void toggleRepeat() => _svc.toggleRepeat();

  // ── State Streams (via ValueNotifier → Stream) ────────────
  @override
  Stream<TrackEntity?> get currentTrackStream =>
      _toStream(_svc.currentTrack);

  @override
  Stream<bool> get isPlayingStream => _toStream(_svc.isPlaying);

  @override
  Stream<Duration> get positionStream => _toStream(_svc.position);

  @override
  Stream<Duration> get durationStream => _toStream(_svc.duration);

  @override
  Stream<String?> get errorStream => _toStream(_svc.error);

  // ── Getters ───────────────────────────────────────────────
  @override
  TrackEntity? get currentTrack => _svc.currentTrack.value;

  @override
  bool get isPlaying => _svc.isPlaying.value;

  @override
  Duration get position => _svc.position.value;

  @override
  Duration get duration => _svc.duration.value;

  @override
  bool get hasNext => _svc.hasNext;

  @override
  bool get hasPrevious => _svc.hasPrevious;

  @override
  List<TrackEntity> get queue => _svc.trackQueue;

  @override
  int get currentQueueIndex => _svc.currentQueueIndex;

  // ── Internal helper ───────────────────────────────────────
  Stream<T> _toStream<T>(dynamic notifier) {
    return Stream.multi((controller) {
      // ignore: avoid_dynamic_calls
      void listener() => controller.add(notifier.value as T);
      // ignore: avoid_dynamic_calls
      notifier.addListener(listener);
      controller.onCancel = () {
        // ignore: avoid_dynamic_calls
        notifier.removeListener(listener);
      };
    });
  }
}

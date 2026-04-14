// cspell:disable
import '../../models/track_entity.dart';

/// ============================================================
/// I AUDIO REPOSITORY — Playback control contract
/// Implementations: data/repositories/audio_repository_impl.dart
/// ============================================================
abstract class IAudioRepository {
  // ── Playback Control ──────────────────────────────────────
  Future<void> playTrack(TrackEntity track, {List<TrackEntity>? queue});
  Future<void> play();
  Future<void> pause();
  Future<void> togglePlayPause();
  Future<void> stop();
  Future<void> next();
  Future<void> previous();
  Future<void> seek(Duration position);
  Future<void> seekRelative(Duration offset);

  // ── Queue Management ──────────────────────────────────────
  void setQueue(List<TrackEntity> tracks, {int initialIndex = 0});
  void addToQueue(TrackEntity track);
  void addNext(TrackEntity track);
  void removeFromQueue(int index);
  void clearQueue();

  // ── Playback Settings ─────────────────────────────────────
  Future<void> setVolume(double volume);
  Future<void> setSpeed(double speed);
  void toggleShuffle();
  void toggleRepeat();

  // ── State Streams ─────────────────────────────────────────
  Stream<TrackEntity?> get currentTrackStream;
  Stream<bool> get isPlayingStream;
  Stream<Duration> get positionStream;
  Stream<Duration> get durationStream;
  Stream<String?> get errorStream;

  // ── Getters ───────────────────────────────────────────────
  TrackEntity? get currentTrack;
  bool get isPlaying;
  Duration get position;
  Duration get duration;
  bool get hasNext;
  bool get hasPrevious;
  List<TrackEntity> get queue;
  int get currentQueueIndex;
}

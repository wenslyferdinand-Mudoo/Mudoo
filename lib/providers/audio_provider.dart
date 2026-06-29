// cspell:disable
import 'dart:async';
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../main.dart';
import '../core_engine/core_engine.dart';
import '../services/unified_audio_service.dart';
import '../models/audio_model.dart' show Song, PlaybackMode;
import '../models/track_entity.dart';
import '../features/lyrics/lyrics_model.dart';
import '../features/lyrics/lyrics_repository.dart';

/// ============================================================
/// RIVERPOD PROVIDERS - Synchronisation Temps Réel
/// Architecture: UI → Riverpod → UnifiedAudioService → Player
/// ============================================================

/// Provider du service audio (lazy initialization)
final unifiedAudioServiceProvider = Provider<UnifiedAudioService>((ref) {
  return UnifiedAudioService.instance;
});

/// Provider pour la piste actuelle (observée en temps réel)
final currentTrackProvider = StreamProvider<TrackEntity?>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.currentTrack.value;

  await for (final track in _valueNotifierToStream(service.currentTrack)) {
    yield track;
  }
});

/// Stream provider pour la piste actuelle (alias pour compatibilité)
final currentTrackStreamProvider = StreamProvider<TrackEntity?>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.currentTrack.value;

  await for (final track in _valueNotifierToStream(service.currentTrack)) {
    yield track;
  }
});

/// Provider pour l'état de lecture (playing/paused)
final isPlayingProvider = StreamProvider<bool>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.isPlaying.value;

  await for (final playing in _valueNotifierToStream(service.isPlaying)) {
    yield playing;
  }
});

/// Provider pour la position de lecture (mise à jour temps réel)
final positionProvider = StreamProvider<Duration>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.position.value;

  await for (final pos in _valueNotifierToStream(service.position)) {
    yield pos;
  }
});

/// Provider pour la durée totale
final durationProvider = StreamProvider<Duration>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.duration.value;

  await for (final dur in _valueNotifierToStream(service.duration)) {
    yield dur;
  }
});

/// Provider pour le mode de lecture
final playbackModeProvider = StreamProvider<PlaybackMode>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield _mapToPlaybackMode(
    service.playbackMode.value,
    service.isShuffled.value,
  );

  await for (final _ in _valueNotifierToStream(service.playbackMode)) {
    yield _mapToPlaybackMode(
      service.playbackMode.value,
      service.isShuffled.value,
    );
  }
});

/// Provider pour le mode shuffle
final isShuffledProvider = StreamProvider<bool>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.isShuffled.value;

  await for (final shuffled in _valueNotifierToStream(service.isShuffled)) {
    yield shuffled;
  }
});

/// Provider pour le volume
final volumeProvider = StreamProvider<double>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.volume.value;

  await for (final vol in _valueNotifierToStream(service.volume)) {
    yield vol;
  }
});

/// Provider pour la vitesse de lecture
final speedProvider = StreamProvider<double>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.speed.value;

  await for (final spd in _valueNotifierToStream(service.speed)) {
    yield spd;
  }
});

/// Provider pour l'état de chargement
final isLoadingProvider = StreamProvider<bool>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.isLoading.value;

  await for (final loading in _valueNotifierToStream(service.isLoading)) {
    yield loading;
  }
});

/// Provider pour l'état de buffering
final isBufferingProvider = StreamProvider<bool>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.isBuffering.value;

  await for (final buffering in _valueNotifierToStream(service.isBuffering)) {
    yield buffering;
  }
});

/// Provider pour les données de visualisation audio
final waveformDataProvider = StreamProvider<List<double>>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.waveformData.value;

  await for (final data in _valueNotifierToStream(service.waveformData)) {
    yield data;
  }
});

/// Provider pour l'intensité des basses
final bassIntensityProvider = StreamProvider<double>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.bassIntensity.value;

  await for (final intensity in _valueNotifierToStream(service.bassIntensity)) {
    yield intensity;
  }
});

/// Provider pour le beat phase
final beatPhaseProvider = StreamProvider<double>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.beatPhase.value;

  await for (final phase in _valueNotifierToStream(service.beatPhase)) {
    yield phase;
  }
});

/// Provider pour l'amplitude globale
final amplitudeProvider = StreamProvider<double>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.amplitude.value;

  await for (final amp in _valueNotifierToStream(service.amplitude)) {
    yield amp;
  }
});

/// Provider pour la playlist/queue
final queueProvider = Provider<List<TrackEntity>>((ref) {
  final service = ref.watch(unifiedAudioServiceProvider);
  return service.trackQueue;
});

/// Provider pour l'index actuel dans la queue
final currentIndexProvider = Provider<int>((ref) {
  final service = ref.watch(unifiedAudioServiceProvider);
  return service.currentQueueIndex;
});

/// Provider pour le pourcentage de progression
final progressProvider = Provider<double>((ref) {
  final service = ref.watch(unifiedAudioServiceProvider);
  return service.progressPercent;
});

/// Provider pour savoir s'il y a une piste suivante
final hasNextProvider = Provider<bool>((ref) {
  final service = ref.watch(unifiedAudioServiceProvider);
  return service.hasNext;
});

/// Provider pour savoir s'il y a une piste précédente
final hasPreviousProvider = Provider<bool>((ref) {
  final service = ref.watch(unifiedAudioServiceProvider);
  return service.hasPrevious;
});

/// Provider pour les erreurs
final audioErrorProvider = StreamProvider<String?>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.error.value;

  await for (final err in _valueNotifierToStream(service.error)) {
    yield err;
  }
});

/// Provider pour les paroles (Lyrics) de la piste actuelle
final lyricsProvider = FutureProvider<Lyrics?>((ref) async {
  final currentTrack = ref.watch(currentTrackProvider).valueOrNull;
  if (currentTrack == null) return null;

  final repo = LyricsRepository();
  return await repo.getForSong(currentTrack.id);
});

/// Provider pour la ligne de paroles active (karaoke)
final activeLyricIndexProvider = Provider<int>((ref) {
  final lyrics = ref.watch(lyricsProvider).valueOrNull;
  if (lyrics == null || !lyrics.isSynced) return -1;

  final pos = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
  return lyrics.activeIndexAt(pos.inMilliseconds);
});

/// ============================================================
/// STATE NOTIFIER POUR CONTRÔLE COMPLET
/// ============================================================

/// Notifier pour les actions de lecture
final audioControlProvider = Provider<AudioController>((ref) {
  final service = ref.read(unifiedAudioServiceProvider);
  final orchestrator = ref.read(orchestratorProvider);
  return AudioController(service, orchestrator);
});

class AudioController {
  final UnifiedAudioService _service;
  final MudooOrchestrator _orchestrator;

  AudioController(this._service, this._orchestrator);

  void play() => _orchestrator.emit(MudooEvent(type: EventTypes.playbackPlayRequested));
  void pause() => _orchestrator.emit(MudooEvent(type: EventTypes.playbackPauseRequested));
  void playPause() => _orchestrator.emit(MudooEvent(type: EventTypes.playbackToggleRequested));
  void stop() => _orchestrator.emit(MudooEvent(type: EventTypes.playbackStopRequested));
  void next() => _orchestrator.emit(MudooEvent(type: EventTypes.playbackNextRequested));
  void previous() => _orchestrator.emit(MudooEvent(type: EventTypes.playbackPrevRequested));
  void seek(Duration position) => _orchestrator.emit(MudooEvent(
    type: EventTypes.playbackSeekRequested,
    payload: {'position': position.inMilliseconds},
  ));
  Future<void> seekRelative(Duration offset) => _service.seekToRelative(offset);

  Future<void> playSong(Song song) => _service.playSong(song);
  Future<void> playTrack(TrackEntity track, {List<TrackEntity>? queue}) =>
      _service.playTrack(track, queue: queue);

  void toggleShuffle() => _service.toggleShuffle();
  void toggleRepeat() => _service.toggleRepeat();

  Future<void> setVolume(double volume) => _service.setVolume(volume);
  Future<void> setSpeed(double speed) => _service.setSpeed(speed);

  void addToQueue(TrackEntity track) => _service.addToQueue(track);
  void addNext(TrackEntity track) => _service.addNext(track);
  void removeFromQueue(int index) => _service.removeFromQueue(index);
  void clearQueue() => _service.clearQueue();
  void setQueue(List<TrackEntity> tracks, {int initialIndex = 0}) =>
      _service.setQueue(tracks, initialIndex: initialIndex);

  UnifiedAudioService get service => _service;
}

/// ============================================================
/// WIDGET POUR ÉCOUTER LES CHANGEMENTS (Listener)
/// ============================================================

/// Widget qui écoute les changements audio et rebuild automatiquement
class AudioStateListener extends ConsumerWidget {
  final Widget Function(
    BuildContext context,
    AudioStateSnapshot state,
    WidgetRef ref,
  )
  builder;

  const AudioStateListener({super.key, required this.builder});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPlaying = ref.watch(isPlayingProvider).valueOrNull ?? false;
    final position = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
    final duration = ref.watch(durationProvider).valueOrNull ?? Duration.zero;
    final currentTrack = ref.watch(currentTrackStreamProvider).valueOrNull;
    final playbackMode =
        ref.watch(playbackModeProvider).valueOrNull ?? PlaybackMode.normal;
    final isShuffled = ref.watch(isShuffledProvider).valueOrNull ?? false;
    final isBuffering = ref.watch(isBufferingProvider).valueOrNull ?? false;
    final isLoading = ref.watch(isLoadingProvider).valueOrNull ?? false;

    final state = AudioStateSnapshot(
      isPlaying: isPlaying,
      position: position,
      duration: duration,
      currentTrack: currentTrack,
      playbackMode: playbackMode,
      isShuffled: isShuffled,
      isBuffering: isBuffering,
      isLoading: isLoading,
      progress: duration.inMilliseconds > 0
          ? position.inMilliseconds / duration.inMilliseconds
          : 0.0,
    );

    return builder(context, state, ref);
  }
}

/// Snapshot de l'état audio pour les widgets
class AudioStateSnapshot {
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final TrackEntity? currentTrack;
  final PlaybackMode playbackMode;
  final bool isShuffled;
  final bool isBuffering;
  final bool isLoading;
  final double progress;

  const AudioStateSnapshot({
    required this.isPlaying,
    required this.position,
    required this.duration,
    this.currentTrack,
    required this.playbackMode,
    required this.isShuffled,
    required this.isBuffering,
    required this.isLoading,
    required this.progress,
  });

  String get formattedPosition => _formatDuration(position);
  String get formattedDuration => _formatDuration(duration);
  String get formattedTimeRemaining => _formatDuration(duration - position);

  String _formatDuration(Duration d) {
    if (d.isNegative) return '0:00';
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (d.inHours > 0) {
      final hours = d.inHours.toString().padLeft(2, '0');
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }
}

/// ============================================================
/// HELPERS
/// ============================================================

/// Convertit un ValueNotifier en Stream pour Riverpod
Stream<T> _valueNotifierToStream<T>(ValueNotifier<T> notifier) async* {
  final controller = StreamController<T>.broadcast();

  void listener() {
    controller.add(notifier.value);
  }

  notifier.addListener(listener);
  controller.add(notifier.value);

  // Clean up when stream is cancelled
  controller.onCancel = () {
    notifier.removeListener(listener);
    controller.close();
  };

  await controller.done;
}

/// Map les modes internes vers PlaybackMode
PlaybackMode _mapToPlaybackMode(PlaybackMode mode, bool shuffled) {
  if (shuffled) return PlaybackMode.shuffle;
  return mode;
}

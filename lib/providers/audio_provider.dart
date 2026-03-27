import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:audio_service/audio_service.dart';
import '../services/audio_player_handler.dart';
import '../models/audio_model.dart';

/// ============================================
/// RIVERPOD PROVIDERS - Audio State Management
/// ============================================

/// Provider pour le AudioPlayerHandler (background audio service)
final audioHandlerProvider = Provider<AudioPlayerHandler?>((ref) => null);

/// État du lecteur audio
final audioStateProvider = StateNotifierProvider<AudioStateNotifier, AudioState>(
  (ref) => AudioStateNotifier(),
);

/// Provider pour la chanson actuelle
final currentSongProvider = Provider<Song?>((ref) {
  final audioState = ref.watch(audioStateProvider);
  return audioState.currentSong;
});

/// Provider pour l'état de lecture (playing/paused)
final isPlayingProvider = Provider<bool>((ref) {
  final audioState = ref.watch(audioStateProvider);
  return audioState.isPlaying;
});

/// Provider pour la position de lecture
final positionProvider = Provider<Duration>((ref) {
  final audioState = ref.watch(audioStateProvider);
  return audioState.position;
});

/// Provider pour la durée totale
final durationProvider = Provider<Duration?>((ref) {
  final audioState = ref.watch(audioStateProvider);
  return audioState.duration;
});

/// Provider pour la playlist
final playlistProvider = Provider<List<Song>>((ref) {
  final audioState = ref.watch(audioStateProvider);
  return audioState.playlist;
});

/// Provider pour le mode de lecture
final playbackModeProvider = Provider<PlaybackMode>((ref) {
  final audioState = ref.watch(audioStateProvider);
  return audioState.playbackMode;
});

/// ============================================
/// AUDIO STATE NOTIFIER
/// ============================================

class AudioStateNotifier extends StateNotifier<AudioState> {
  AudioPlayerHandler? _handler;

  AudioStateNotifier() : super(AudioState.initial());

  /// Initialiser avec le handler
  void initialize(AudioPlayerHandler handler) {
    _handler = handler;
    
    // Écouter les changements
    handler.playlistStream.listen((playlist) {
      state = state.copyWith(playlist: playlist);
    });

    handler.currentIndexStream.listen((index) {
      state = state.copyWith(
        currentIndex: index,
        currentSong: handler.currentSong,
      );
    });

    handler.playbackModeStream.listen((mode) {
      state = state.copyWith(playbackMode: mode);
    });

    // Écouter l'état de lecture audio_service
    handler.playbackState.listen((playbackState) {
      state = state.copyWith(
        isPlaying: playbackState.playing,
        processingState: playbackState.processingState,
      );
    });

    // Position et durée depuis le player
    handler.player.positionStream.listen((position) {
      state = state.copyWith(position: position);
    });

    handler.player.durationStream.listen((duration) {
      state = state.copyWith(duration: duration);
    });
  }

  /// Actions
  Future<void> play() async => await _handler?.play();
  Future<void> pause() async => await _handler?.pause();
  Future<void> stop() async => await _handler?.stop();
  Future<void> next() async => await _handler?.skipToNext();
  Future<void> previous() async => await _handler?.skipToPrevious();
  
  Future<void> seek(Duration position) async {
    await _handler?.seek(position);
  }

  Future<void> playSong(Song song) async {
    await _handler?.playSong(song);
  }

  void setPlaylist(List<Song> songs, {int initialIndex = 0}) {
    _handler?.setPlaylist(songs, initialIndex: initialIndex);
  }

  void addToPlaylist(Song song) {
    _handler?.addToPlaylist(song);
  }

  void removeFromPlaylist(int index) {
    _handler?.removeFromPlaylist(index);
  }

  void setPlaybackMode(PlaybackMode mode) {
    _handler?.setPlaybackMode(mode);
  }

  void toggleShuffle() {
    final newMode = state.playbackMode == PlaybackMode.shuffle
        ? PlaybackMode.normal
        : PlaybackMode.shuffle;
    setPlaybackMode(newMode);
  }

  void toggleRepeat() {
    final modes = [
      PlaybackMode.normal,
      PlaybackMode.repeatAll,
      PlaybackMode.repeatOne,
    ];
    final currentIndex = modes.indexOf(state.playbackMode);
    final nextIndex = (currentIndex + 1) % modes.length;
    setPlaybackMode(modes[nextIndex]);
  }

  Future<void> setSpeed(double speed) async {
    await _handler?.setSpeed(speed);
  }

  Future<void> setVolume(double volume) async {
    await _handler?.setVolume(volume);
  }
}

/// ============================================
/// AUDIO STATE CLASS
/// ============================================

class AudioState {
  final Song? currentSong;
  final List<Song> playlist;
  final int currentIndex;
  final bool isPlaying;
  final Duration position;
  final Duration? duration;
  final PlaybackMode playbackMode;
  final AudioProcessingState processingState;

  const AudioState({
    this.currentSong,
    required this.playlist,
    required this.currentIndex,
    required this.isPlaying,
    required this.position,
    this.duration,
    required this.playbackMode,
    required this.processingState,
  });

  factory AudioState.initial() {
    return const AudioState(
      playlist: [],
      currentIndex: -1,
      isPlaying: false,
      position: Duration.zero,
      duration: null,
      playbackMode: PlaybackMode.normal,
      processingState: AudioProcessingState.idle,
    );
  }

  AudioState copyWith({
    Song? currentSong,
    List<Song>? playlist,
    int? currentIndex,
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    PlaybackMode? playbackMode,
    AudioProcessingState? processingState,
  }) {
    return AudioState(
      currentSong: currentSong ?? this.currentSong,
      playlist: playlist ?? this.playlist,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      playbackMode: playbackMode ?? this.playbackMode,
      processingState: processingState ?? this.processingState,
    );
  }
}

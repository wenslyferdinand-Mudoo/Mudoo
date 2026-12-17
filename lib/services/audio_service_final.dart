import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' as ja hide PlayerState;
import 'package:audio_session/audio_session.dart';
import '../models/audio_model.dart';

/// =====================================================
/// AUDIO PLAYER SERVICE
/// Production Ready — Mudoo Architecture
/// =====================================================
class AudioPlayerService {
  /// ---------------- SINGLETON ----------------
  static final AudioPlayerService _instance = AudioPlayerService._internal();
  factory AudioPlayerService() => _instance;
  static AudioPlayerService get instance => _instance;
  AudioPlayerService._internal();

  /// ---------------- PLAYER ----------------
  final ja.AudioPlayer _player = ja.AudioPlayer();

  /// ---------------- STATE ----------------
  final ValueNotifier<bool> isPlaying = ValueNotifier(false);
  final ValueNotifier<bool> isLoading = ValueNotifier(false);
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> duration = ValueNotifier(Duration.zero);
  final ValueNotifier<String?> error = ValueNotifier(null);

  Song? _currentSong;
  final List<Song> _queue = [];

  StreamSubscription? _playerStateSub;
  StreamSubscription? _positionSub;
  StreamSubscription? _durationSub;

  bool _initialized = false;

  /// =====================================================
  /// INITIALIZATION
  /// =====================================================
  Future<void> initialize() async {
    if (_initialized) return;

    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());

    _listenPlayerState();
    _listenPosition();
    _listenDuration();

    _initialized = true;
  }

  Future<void> init() async => initialize();

  /// =====================================================
  /// LISTENERS
  /// =====================================================

  void _listenPlayerState() {
    _playerStateSub = _player.playerStateStream.listen(
      (state) {
        final processing = state.processingState;

        /// Loading states
        isLoading.value =
            processing == ja.ProcessingState.loading ||
            processing == ja.ProcessingState.buffering;

        /// Playing state
        isPlaying.value = state.playing;

        /// Completed
        if (processing == ja.ProcessingState.completed) {
          stop();
        }
      },
      onError: (e) {
        error.value = e.toString();
      },
    );
  }

  void _listenPosition() {
    _positionSub = _player.positionStream.listen((pos) {
      position.value = pos;
    });
  }

  void _listenDuration() {
    _durationSub = _player.durationStream.listen((dur) {
      if (dur != null) {
        duration.value = dur;
      }
    });
  }

  /// =====================================================
  /// LOAD AUDIO SOURCE
  /// =====================================================
  Future<void> load(String url, {Song? song}) async {
    try {
      error.value = null;
      isLoading.value = true;
      _currentSong = song;

      await _player.setAudioSource(ja.AudioSource.uri(Uri.parse(url)));

      isLoading.value = false;
    } catch (e) {
      error.value = 'Audio loading failed: $e';
      isLoading.value = false;
    }
  }

  /// =====================================================
  /// CONTROLS
  /// =====================================================

  Future<void> play() async {
    try {
      await _player.play();
    } catch (e) {
      error.value = e.toString();
    }
  }

  Future<void> pause() async {
    await _player.pause();
  }

  Future<void> resume() async {
    await _player.play();
  }

  Future<void> stop() async {
    await _player.stop();
    await _player.seek(Duration.zero);
  }

  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;

    // Get current index in queue
    final currentIndex = _queue.indexWhere(
      (song) => song.id == _currentSong?.id,
    );

    if (currentIndex > 0) {
      // Play previous song
      final previousSong = _queue[currentIndex - 1];
      await playSong(previousSong, queue: _queue, startIndex: currentIndex - 1);
    } else {
      // If at first song, restart current song
      if (_currentSong != null) {
        await seek(Duration.zero);
        if (!isPlaying.value) {
          await play();
        }
      }
    }
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;

    // Get current index in queue
    final currentIndex = _queue.indexWhere(
      (song) => song.id == _currentSong?.id,
    );

    if (currentIndex >= 0 && currentIndex < _queue.length - 1) {
      // Play next song
      final nextSong = _queue[currentIndex + 1];
      await playSong(nextSong, queue: _queue, startIndex: currentIndex + 1);
    } else if (currentIndex == _queue.length - 1) {
      // If at last song, stop or loop based on preference
      await stop();
    }
  }

  /// Get current song
  Song? get currentSong => _currentSong;

  /// =====================================================
  /// HELPERS
  /// =====================================================

  String formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  double progressPercent() {
    if (duration.value.inMilliseconds == 0) return 0;

    return position.value.inMilliseconds / duration.value.inMilliseconds;
  }

  /// =====================================================
  /// QUEUE MANAGEMENT
  /// =====================================================

  void clearQueue() {
    _queue.clear();
  }

  void addToQueue(dynamic songOrSongs) {
    if (songOrSongs is List<Song>) {
      _queue.addAll(songOrSongs);
    } else if (songOrSongs is Song) {
      _queue.add(songOrSongs);
    }
  }

  Future<void> playSong(
    Song song, {
    List<Song>? queue,
    int startIndex = 0,
  }) async {
    if (queue != null) {
      _queue.clear();
      _queue.addAll(queue);
    }
    _currentSong = song;
    await load(song.filePath, song: song);
    await play();
  }

  /// =====================================================
  /// STATE STREAM (for UI compatibility)
  /// =====================================================

  /// Stream of PlayerState for widgets to listen to
  Stream<PlayerState> get stateStream async* {
    while (true) {
      await Future.delayed(const Duration(milliseconds: 100));
      yield PlayerState(
        currentSong: _currentSong,
        playbackState: isPlaying.value
            ? PlaybackState.playing
            : isLoading.value
            ? PlaybackState.buffering
            : PlaybackState.stopped,
        currentPosition: position.value.inMilliseconds,
        duration: duration.value.inMilliseconds,
      );
    }
  }

  /// Current state accessor
  PlayerState get currentState {
    return PlayerState(
      currentSong: _currentSong,
      playbackState: isPlaying.value
          ? PlaybackState.playing
          : isLoading.value
          ? PlaybackState.buffering
          : PlaybackState.stopped,
      currentPosition: position.value.inMilliseconds,
      duration: duration.value.inMilliseconds,
    );
  }

  /// =====================================================
  /// RECOMMENDATIONS & PLAYLISTS (for UI compatibility)
  /// =====================================================

  Future<List<dynamic>> getRecommendedSongs() async {
    return [];
  }

  Future<List<dynamic>> getRecentPlaylists() async {
    return [];
  }

  Future<List<dynamic>> getTrendingSongs() async {
    return [];
  }

  /// =====================================================
  /// DISPOSE (CRITICAL)
  /// =====================================================
  Future<void> dispose() async {
    await _playerStateSub?.cancel();
    await _positionSub?.cancel();
    await _durationSub?.cancel();

    await _player.dispose();

    isPlaying.dispose();
    isLoading.dispose();
    position.dispose();
    duration.dispose();
    error.dispose();

    _initialized = false;
  }
}

// Alias for backward compatibility
typedef AudioService = AudioPlayerService;

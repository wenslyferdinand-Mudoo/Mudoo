// cspell:disable
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import '../models/track_entity.dart';

/// =====================================================
/// MUDOO AUDIO SERVICE - Architecture Professionnelle
/// Service audio unifié avec background playback
/// =====================================================
///
/// Architecture: UI → ValueNotifiers → AudioPlayerHandler → just_audio
///
/// Features:
/// - Background playback avec notification système
/// - MediaSessionCompat (lockscreen, BT, casque)
/// - Synchronisation temps réel UI ↔ Player
/// - Queue management avec shuffle & repeat
/// - Audio focus & interruptions handling
/// - Visualisation audio temps réel

class MudooAudioService extends BaseAudioHandler
    with SeekHandler, QueueHandler {
  /// ---------------- SINGLETON ----------------
  static final MudooAudioService _instance = MudooAudioService._internal();
  factory MudooAudioService() => _instance;
  static MudooAudioService get instance => _instance;

  ja.AudioPlayer? _player;
  ja.AudioPlayer get player => _player ??= ja.AudioPlayer();

  AudioSession? _session;
  bool _initialized = false;

  /// ---------------- PLAYBACK STATE (ValueNotifiers pour UI) ----------------
  final ValueNotifier<bool> isPlaying = ValueNotifier(false);
  final ValueNotifier<bool> isLoading = ValueNotifier(false);
  final ValueNotifier<bool> isBuffering = ValueNotifier(false);
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> duration = ValueNotifier(Duration.zero);
  final ValueNotifier<double> volume = ValueNotifier(1.0);
  final ValueNotifier<double> speed = ValueNotifier(1.0);
  final ValueNotifier<String?> error = ValueNotifier(null);

  /// ---------------- REPEAT & SHUFFLE ----------------
  final ValueNotifier<RepeatMode> repeatMode = ValueNotifier(RepeatMode.off);
  final ValueNotifier<bool> isShuffled = ValueNotifier(false);

  /// ---------------- CURRENT TRACK ----------------
  final ValueNotifier<TrackEntity?> currentTrack = ValueNotifier(null);

  /// ---------------- QUEUE ----------------
  final List<TrackEntity> _queue = [];
  final List<TrackEntity> _originalQueue = [];
  int _currentIndex = 0;

  /// ---------------- VISUALIZATION ----------------
  final ValueNotifier<List<double>> waveformData = ValueNotifier(
    List.filled(64, 0.0),
  );
  final ValueNotifier<double> amplitude = ValueNotifier(0.0);
  final ValueNotifier<double> bassIntensity = ValueNotifier(0.0);
  final ValueNotifier<double> midIntensity = ValueNotifier(0.0);
  final ValueNotifier<double> trebleIntensity = ValueNotifier(0.0);
  final ValueNotifier<double> bpm = ValueNotifier(120.0);
  final ValueNotifier<double> beatPhase = ValueNotifier(0.0);

  Timer? _visualizerTimer;
  Timer? _beatTimer;
  final List<double> _fftBuffer = List.filled(64, 0.0);
  double _energyLevel = 0.0;

  /// ---------------- STREAM SUBSCRIPTIONS ----------------
  StreamSubscription? _playerStateSub;
  StreamSubscription? _positionSub;
  StreamSubscription? _durationSub;
  StreamSubscription? _processingStateSub;

  MudooAudioService._internal() {
    _init();
  }

  /// =====================================================
  /// INITIALIZATION
  /// =====================================================

  Future<void> _init() async {
    if (_initialized) return;

    try {
      // Configure audio session
      _session = await AudioSession.instance;
      await _session!.configure(const AudioSessionConfiguration.music());

      // Handle audio interruptions (appels, notifications)
      _session!.interruptionEventStream.listen((event) {
        if (event.begin) {
          if (event.type == AudioInterruptionType.pause ||
              event.type == AudioInterruptionType.unknown) {
            pause();
          }
        } else {
          if (event.type == AudioInterruptionType.pause && isPlaying.value) {
            play();
          }
        }
      });

      // Listen to player streams
      _listenPlayerState();
      _listenPosition();
      _listenDuration();
      _listenProcessingState();

      // Start visualizer
      _startVisualizerSimulation();
      _startBeatTimer();

      // Initialize playback state
      playbackState.add(
        PlaybackState(
          controls: [
            MediaControl.skipToPrevious,
            MediaControl.play,
            MediaControl.skipToNext,
          ],
          systemActions: {
            MediaAction.seek,
            MediaAction.seekForward,
            MediaAction.seekBackward,
          },
          androidCompactActionIndices: [0, 1, 2],
          processingState: AudioProcessingState.idle,
        ),
      );

      _initialized = true;
    } catch (e) {
      error.value = 'Audio initialization failed: $e';
    }
  }

  /// =====================================================
  /// STREAM LISTENERS (Synchronisation temps réel)
  /// =====================================================

  void _listenPlayerState() {
    _playerStateSub = player.playerStateStream.listen((state) {
      final playing = state.playing;
      isPlaying.value = playing;

      final processingState = _mapProcessingState(state.processingState);
      final buffering = state.processingState == ja.ProcessingState.buffering;
      isBuffering.value = buffering;

      // Update MediaSession playback state
      playbackState.add(
        playbackState.value.copyWith(
          playing: playing,
          processingState: processingState,
          controls: _getControls(playing),
          updatePosition: position.value,
          bufferedPosition: player.bufferedPosition,
          speed: speed.value,
        ),
      );

      // Track completed
      if (state.processingState == ja.ProcessingState.completed) {
        _onTrackCompleted();
      }
    }, onError: (e) => error.value = 'Player state error: $e');
  }

  void _listenPosition() {
    // ignore: avoid_renaming_method_parameters
    _positionSub = player.positionStream.listen((pos) {
      position.value = pos;
      // Update MediaSession position
      playbackState.add(playbackState.value.copyWith(updatePosition: pos));
    }, onError: (e) => error.value = 'Position error: $e');
  }

  void _listenDuration() {
    // ignore: avoid_renaming_method_parameters
    _durationSub = player.durationStream.listen((dur) {
      if (dur != null) {
        duration.value = dur;
        // Update MediaItem with duration
        if (currentTrack.value != null) {
          mediaItem.add(_createMediaItem(currentTrack.value!, dur));
        }
      }
    }, onError: (e) => error.value = 'Duration error: $e');
  }

  void _listenProcessingState() {
    _processingStateSub = player.processingStateStream.listen((state) {
      isLoading.value = state == ja.ProcessingState.loading;
    }, onError: (e) => error.value = 'Processing state error: $e');
  }

  /// =====================================================
  /// CORE PLAYBACK CONTROLS (MediaSession)
  /// =====================================================

  @override
  Future<void> play() async {
    try {
      await player.play();
    } catch (e) {
      error.value = 'Play error: $e';
    }
  }

  @override
  Future<void> pause() async {
    try {
      await player.pause();
    } catch (e) {
      error.value = 'Pause error: $e';
    }
  }

  @override
  Future<void> stop() async {
    try {
      await player.stop();
      await player.seek(Duration.zero);
      isPlaying.value = false;
      await super.stop();
    } catch (e) {
      error.value = 'Stop error: $e';
    }
  }

  @override
  // ignore: avoid_renaming_method_parameters
  Future<void> seek(Duration pos) async {
    try {
      await player.seek(pos);
    } catch (e) {
      error.value = 'Seek error: $e';
    }
  }

  Future<void> seekToRelative(Duration offset) async {
    final newPosition = position.value + offset;
    final clampedPosition = newPosition.isNegative
        ? Duration.zero
        : newPosition > duration.value
        ? duration.value
        : newPosition;
    await seek(clampedPosition);
  }

  Future<void> playPause() async {
    if (isPlaying.value) {
      await pause();
    } else {
      await play();
    }
  }

  /// =====================================================
  /// QUEUE NAVIGATION (MediaSession)
  /// =====================================================

  @override
  Future<void> skipToNext() async {
    if (_queue.isEmpty) return;

    if (_currentIndex < _queue.length - 1) {
      _currentIndex++;
      await _playCurrentTrack();
    } else if (repeatMode.value == RepeatMode.all) {
      _currentIndex = 0;
      await _playCurrentTrack();
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (_queue.isEmpty) return;

    // Si plus de 3 secondes, recommencer le morceau
    if (position.value.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }

    if (_currentIndex > 0) {
      _currentIndex--;
      await _playCurrentTrack();
    } else if (repeatMode.value == RepeatMode.all) {
      _currentIndex = _queue.length - 1;
      await _playCurrentTrack();
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _queue.length) return;
    _currentIndex = index;
    await _playCurrentTrack();
  }

  /// =====================================================
  /// SHUFFLE & REPEAT
  /// =====================================================

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final wasShuffled = isShuffled.value;
    isShuffled.value = shuffleMode == AudioServiceShuffleMode.all;

    if (isShuffled.value && !wasShuffled) {
      // Save original queue
      _originalQueue.clear();
      _originalQueue.addAll(_queue);

      // Shuffle maintaining current track at position 0
      final currentTrackInQueue = _queue[_currentIndex];
      final remaining = _queue
          .where((t) => t.id != currentTrackInQueue.id)
          .toList();
      remaining.shuffle();

      _queue
        ..clear()
        ..add(currentTrackInQueue)
        ..addAll(remaining);

      _currentIndex = 0;
    } else if (!isShuffled.value && wasShuffled) {
      // Restore original order
      final currentTrackId = _queue[_currentIndex].id;
      _queue.clear();
      _queue.addAll(_originalQueue);
      _currentIndex = _queue.indexWhere((t) => t.id == currentTrackId);
      if (_currentIndex < 0) _currentIndex = 0;
    }

    // Update MediaSession queue
    queue.add(_queue.map((t) => _createMediaItem(t)).toList());
  }

  void toggleShuffle() {
    setShuffleMode(
      isShuffled.value
          ? AudioServiceShuffleMode.none
          : AudioServiceShuffleMode.all,
    );
  }

  @override
  // ignore: avoid_renaming_method_parameters
  Future<void> setRepeatMode(AudioServiceRepeatMode mode) async {
    switch (mode) {
      case AudioServiceRepeatMode.none:
        repeatMode.value = RepeatMode.off;
        break;
      case AudioServiceRepeatMode.one:
        repeatMode.value = RepeatMode.one;
        break;
      case AudioServiceRepeatMode.all:
      case AudioServiceRepeatMode.group:
        repeatMode.value = RepeatMode.all;
        break;
    }
  }

  void toggleRepeat() {
    switch (repeatMode.value) {
      case RepeatMode.off:
        setRepeatMode(AudioServiceRepeatMode.all);
        break;
      case RepeatMode.all:
        setRepeatMode(AudioServiceRepeatMode.one);
        break;
      case RepeatMode.one:
        setRepeatMode(AudioServiceRepeatMode.none);
        break;
    }
  }

  /// =====================================================
  /// TRACK LOADING & QUEUE
  /// =====================================================

  Future<void> playTrack(
    TrackEntity track, {
    List<TrackEntity>? trackQueue,
    int startIndex = 0,
  }) async {
    try {
      error.value = null;
      isLoading.value = true;

      // Set up queue
      _queue.clear();
      if (trackQueue != null && trackQueue.isNotEmpty) {
        _queue.addAll(trackQueue);
        _currentIndex = trackQueue.indexWhere((t) => t.id == track.id);
        if (_currentIndex < 0) _currentIndex = startIndex;
      } else {
        _queue.add(track);
        _currentIndex = 0;
      }

      _originalQueue.clear();
      _originalQueue.addAll(_queue);

      // Update MediaSession queue
      queue.value = _queue.map((t) => _createMediaItem(t)).toList();

      await _playCurrentTrack();
    } catch (e) {
      error.value = 'Failed to play track: $e';
      isLoading.value = false;
    }
  }

  Future<void> _playCurrentTrack() async {
    if (_currentIndex >= _queue.length) return;

    final track = _queue[_currentIndex];
    currentTrack.value = track;

    try {
      // Load audio source
      final audioSource = ja.AudioSource.uri(
        Uri.parse(track.path),
        tag: _createMediaItem(track),
      );

      await player.setAudioSource(audioSource);
      await player.play();
      isLoading.value = false;

      // Estimate BPM
      _estimateBpm(track);
    } catch (e) {
      error.value = 'Failed to load audio: $e';
      isLoading.value = false;
    }
  }

  void _onTrackCompleted() {
    switch (repeatMode.value) {
      case RepeatMode.one:
        player.seek(Duration.zero).then((_) => player.play());
        break;
      case RepeatMode.off:
        if (_currentIndex < _queue.length - 1) {
          skipToNext();
        } else {
          stop();
        }
        break;
      case RepeatMode.all:
        if (_currentIndex < _queue.length - 1) {
          skipToNext();
        } else {
          _currentIndex = 0;
          _playCurrentTrack();
        }
        break;
    }
  }

  /// =====================================================
  /// VOLUME & SPEED
  /// =====================================================

  Future<void> setVolume(double vol) async {
    volume.value = vol.clamp(0.0, 1.0);
    await player.setVolume(volume.value);
  }

  @override
  Future<void> setSpeed(double speed) async {
    this.speed.value = speed.clamp(0.25, 2.0);
    await player.setSpeed(this.speed.value);
  }

  /// =====================================================
  /// AUDIO VISUALIZATION
  /// =====================================================

  void _startVisualizerSimulation() {
    _visualizerTimer = Timer.periodic(
      const Duration(milliseconds: 16), // ~60fps
      (timer) {
        if (!isPlaying.value) {
          _decayWaveform();
          return;
        }
        _generateWaveformFromPlayback();
      },
    );
  }

  void _generateWaveformFromPlayback() {
    final random = math.Random();
    final time = DateTime.now().millisecondsSinceEpoch / 1000;

    final progress = duration.value.inMilliseconds > 0
        ? position.value.inMilliseconds / duration.value.inMilliseconds
        : 0.0;

    final sectionMultiplier = 0.8 + (progress * 0.4);

    for (int i = 0; i < 64; i++) {
      final freq = i / 64;
      double value = 0.1 + 0.2 * (1 - freq);
      value += 0.1 * math.sin(time * 2 + i * 0.2);
      value += 0.05 * math.sin(time * 4 + i * 0.5);

      final beatPulse = math.sin(beatPhase.value * 2 * math.pi) * 0.15;
      if (freq < 0.3) value += beatPulse * (1 - freq * 3);

      value += _energyLevel * 0.2 * random.nextDouble() * sectionMultiplier;

      _fftBuffer[i] = value.clamp(0.0, 1.0);
    }

    waveformData.value = List.from(_fftBuffer);
    bassIntensity.value = _fftBuffer.sublist(0, 8).reduce((a, b) => a + b) / 8;
    midIntensity.value =
        _fftBuffer.sublist(16, 32).reduce((a, b) => a + b) / 16;
    trebleIntensity.value =
        _fftBuffer.sublist(48, 64).reduce((a, b) => a + b) / 16;
    amplitude.value = _fftBuffer.reduce((a, b) => a + b) / _fftBuffer.length;
  }

  void _decayWaveform() {
    for (int i = 0; i < _fftBuffer.length; i++) {
      _fftBuffer[i] = _fftBuffer[i] * 0.95;
    }
    waveformData.value = List.from(_fftBuffer);
    bassIntensity.value *= 0.95;
    midIntensity.value *= 0.95;
    trebleIntensity.value *= 0.95;
    amplitude.value *= 0.95;
  }

  void _startBeatTimer() {
    _beatTimer = Timer.periodic(const Duration(milliseconds: 25), (timer) {
      final beatDuration = 60.0 / bpm.value;
      final phaseAdvance = 0.025 / beatDuration;
      beatPhase.value = (beatPhase.value + phaseAdvance) % 1.0;

      if (isPlaying.value) {
        _energyLevel =
            0.3 + bassIntensity.value * 0.5 + midIntensity.value * 0.2;
      } else {
        _energyLevel *= 0.98;
      }
    });
  }

  void _estimateBpm(TrackEntity track) {
    if (track.bpm != null && track.bpm! > 0) {
      bpm.value = track.bpm!;
      return;
    }

    final genre = track.genre?.toLowerCase() ?? '';
    if (genre.contains('techno') || genre.contains('trance')) {
      bpm.value = 128;
    } else if (genre.contains('house')) {
      bpm.value = 124;
    } else if (genre.contains('dubstep') || genre.contains('trap')) {
      bpm.value = 140;
    } else if (genre.contains('hip-hop') || genre.contains('rap')) {
      bpm.value = 90;
    } else if (genre.contains('classical')) {
      bpm.value = 100;
    } else {
      bpm.value = 120;
    }
  }

  /// =====================================================
  /// QUEUE OPERATIONS
  /// =====================================================

  void addToQueue(TrackEntity track) {
    _queue.add(track);
    _originalQueue.add(track);
    queue.value = _queue.map((t) => _createMediaItem(t)).toList();
  }

  void addNext(TrackEntity track) {
    if (_currentIndex < _queue.length) {
      _queue.insert(_currentIndex + 1, track);
      _originalQueue.add(track);
    } else {
      addToQueue(track);
    }
    queue.value = _queue.map((t) => _createMediaItem(t)).toList();
  }

  void removeFromQueue(int index) {
    if (index >= 0 && index < _queue.length && index != _currentIndex) {
      final track = _queue.removeAt(index);
      _originalQueue.removeWhere((t) => t.id == track.id);
      if (index < _currentIndex) {
        _currentIndex--;
      }
      queue.value = _queue.map((t) => _createMediaItem(t)).toList();
    }
  }

  void clearQueue() {
    _queue.clear();
    _originalQueue.clear();
    _currentIndex = 0;
    queue.value = [];
  }

  /// =====================================================
  /// GETTERS
  /// =====================================================

  List<TrackEntity> get queueList => List.unmodifiable(_queue);
  int get currentQueueIndex => _currentIndex;
  int get queueLength => _queue.length;

  double get progressPercent {
    if (duration.value.inMilliseconds == 0) return 0;
    return position.value.inMilliseconds / duration.value.inMilliseconds;
  }

  String get formattedPosition => _formatDuration(position.value);
  String get formattedDuration => _formatDuration(duration.value);
  String get formattedTimeRemaining =>
      _formatDuration(duration.value - position.value);

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (d.inHours > 0) {
      final hours = d.inHours.toString().padLeft(2, '0');
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  /// =====================================================
  /// HELPERS
  /// =====================================================

  MediaItem _createMediaItem(TrackEntity track, [Duration? trackDuration]) {
    return MediaItem(
      id: track.id,
      title: track.title,
      artist: track.artist,
      album: track.album,
      duration: trackDuration ?? track.duration,
      artUri: track.coverPath != null ? Uri.file(track.coverPath!) : null,
      displayTitle: track.displayTitle,
      displaySubtitle: track.displayArtist,
    );
  }

  AudioProcessingState _mapProcessingState(ja.ProcessingState state) {
    switch (state) {
      case ja.ProcessingState.idle:
        return AudioProcessingState.idle;
      case ja.ProcessingState.loading:
        return AudioProcessingState.loading;
      case ja.ProcessingState.buffering:
        return AudioProcessingState.buffering;
      case ja.ProcessingState.ready:
        return AudioProcessingState.ready;
      case ja.ProcessingState.completed:
        return AudioProcessingState.completed;
    }
  }

  List<MediaControl> _getControls(bool playing) {
    return [
      MediaControl.skipToPrevious,
      playing ? MediaControl.pause : MediaControl.play,
      MediaControl.skipToNext,
    ];
  }

  /// =====================================================
  /// DISPOSE
  /// =====================================================

  Future<void> dispose() async {
    _visualizerTimer?.cancel();
    _beatTimer?.cancel();

    await _playerStateSub?.cancel();
    await _positionSub?.cancel();
    await _durationSub?.cancel();
    await _processingStateSub?.cancel();

    await player.dispose();
    _player = null;

    isPlaying.dispose();
    isLoading.dispose();
    isBuffering.dispose();
    position.dispose();
    duration.dispose();
    volume.dispose();
    speed.dispose();
    error.dispose();
    repeatMode.dispose();
    isShuffled.dispose();
    currentTrack.dispose();
    waveformData.dispose();
    amplitude.dispose();
    bassIntensity.dispose();
    midIntensity.dispose();
    trebleIntensity.dispose();
    bpm.dispose();
    beatPhase.dispose();

    _initialized = false;
  }
}

/// =====================================================
/// ENUMS
/// =====================================================
enum RepeatMode { off, all, one }

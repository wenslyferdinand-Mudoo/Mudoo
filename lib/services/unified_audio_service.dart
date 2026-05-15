// cspell:disable
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import '../models/audio_model.dart' show Song, PlaybackMode;
import '../models/track_entity.dart';
import '../core/services/haptic_service.dart';
import '../core/services/play_history_service.dart';
import '../core/services/notification_service.dart';
import 'user_settings_service.dart';

/// Repeat mode enum for playback
enum RepeatMode { off, all, one }

/// ============================================================
/// UNIFIED AUDIO SERVICE - Mudoo Audio Architecture v3.0
/// Service audio unifié, synchronisé temps réel, professionnel
/// ============================================================
///
/// Architecture: UI → Riverpod Providers → UnifiedAudioService → just_audio
///
/// Features:
/// - Single source of truth pour tout le playback
/// - Background playback avec MediaSessionCompat
/// - Notifications système avec contrôles (play/pause/next/prev)
/// - Audio focus handling (appels, notifications)
/// - Synchronisation temps réel UI ↔ Player (250ms)
/// - Queue management avec shuffle & repeat
/// - Visualisation audio simulée (prête pour FFT réel)
/// - Gestion complète du lifecycle (initialize/dispose)
///
/// Usage:
/// ```dart
/// final service = await UnifiedAudioService.initialize();
/// service.playSong(song);
/// ```

class UnifiedAudioService extends BaseAudioHandler
    with SeekHandler, QueueHandler {
  /// ==================== SINGLETON ====================
  static UnifiedAudioService? _instance;
  static bool _initializing = false;

  /// Factory - retourne l'instance existante ou crée une nouvelle
  static UnifiedAudioService get instance {
    if (_instance == null) {
      throw StateError(
        'UnifiedAudioService not initialized. Call initialize() first.',
      );
    }
    return _instance!;
  }

  /// Vérifie si le service est initialisé
  static bool get isInitialized => _instance != null;

  /// Initialize le service (à appeler une seule fois dans main.dart)
  static Future<UnifiedAudioService> initialize() async {
    if (_instance != null) return _instance!;
    if (_initializing) {
      // Attendre que l'initialisation en cours termine
      while (_initializing) {
        await Future.delayed(const Duration(milliseconds: 50));
      }
      return _instance!;
    }

    _initializing = true;
    try {
      _instance = UnifiedAudioService._internal();
      await _instance!._init();
      return _instance!;
    } finally {
      _initializing = false;
    }
  }

  /// ==================== CONSTRUCTORS ====================
  /// Public factory constructor for AudioService.init()
  factory UnifiedAudioService() => instance;

  UnifiedAudioService._internal();

  /// ==================== CORE PLAYER ====================
  ja.AudioPlayer? _player;
  ja.AudioPlayer get player => _player ??= ja.AudioPlayer();

  /// ==================== AUDIO SESSION ====================
  AudioSession? _session;
  bool _audioSessionInitialized = false;

  /// ==================== PLAYBACK STATE (ValueNotifiers) ====================
  /// Ces ValueNotifiers sont observés par Riverpod pour synchronisation temps réel

  final ValueNotifier<bool> isPlaying = ValueNotifier(false);
  final ValueNotifier<bool> isLoading = ValueNotifier(false);
  final ValueNotifier<bool> isBuffering = ValueNotifier(false);
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> duration = ValueNotifier(Duration.zero);
  final ValueNotifier<double> volume = ValueNotifier(1.0);
  final ValueNotifier<double> speed = ValueNotifier(1.0);
  final ValueNotifier<String?> error = ValueNotifier(null);

  /// ==================== REPEAT & SHUFFLE ====================
  final ValueNotifier<PlaybackMode> playbackMode = ValueNotifier(
    PlaybackMode.normal,
  );
  final ValueNotifier<RepeatMode> repeatMode = ValueNotifier(RepeatMode.off);
  final ValueNotifier<bool> isShuffled = ValueNotifier(false);

  /// ==================== CURRENT TRACK ====================
  final ValueNotifier<TrackEntity?> currentTrack = ValueNotifier(null);

  /// ==================== QUEUE ====================
  final List<TrackEntity> _queue = [];
  final List<TrackEntity> _originalQueue = []; // Pour restoration shuffle
  int _currentIndex = 0;

  /// ==================== VISUALIZATION ====================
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

  /// ==================== STREAM SUBSCRIPTIONS ====================
  StreamSubscription? _playerStateSub;
  StreamSubscription? _positionSub;
  StreamSubscription? _durationSub;
  StreamSubscription? _processingStateSub;

  /// ==================== INITIALIZATION ====================
  bool _initialized = false;
  bool get initialized => _initialized;

  /// ============================================================
  /// INITIALIZATION
  /// ============================================================

  Future<void> _init() async {
    if (_initialized) return;

    try {
      // 1. Configure Audio Session (focus, interruptions)
      await _initAudioSession();

      // 2. Setup player stream listeners (synchronisation temps réel)
      _setupPlayerListeners();

      // 3. Start visualizer & beat simulation
      _startVisualizerSimulation();
      _startBeatTimer();

      // 4. Initialize MediaSession state
      _updateMediaSessionState();

      // 5. Sync notification controls when user setting changes
      UserSettingsService.instance.notificationControls.addListener(
        _syncPlaybackStateToMediaSession,
      );

      _initialized = true;
    } catch (e) {
      error.value = 'Audio initialization failed: $e';
    }
  }

  Future<void> _initAudioSession() async {
    if (_audioSessionInitialized) return;

    try {
      _session = await AudioSession.instance;
      // Explicit Bluetooth-aware configuration:
      // - iOS: allowBluetooth (HFP) + allowBluetoothA2dp (high-quality stereo)
      // - Android: USAGE_MEDIA ensures auto-routing to BT headsets/speakers
      await _session!.configure(
        AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.allowBluetooth |
              AVAudioSessionCategoryOptions.allowBluetoothA2dp,
          avAudioSessionMode: AVAudioSessionMode.defaultMode,
          avAudioSessionRouteSharingPolicy:
              AVAudioSessionRouteSharingPolicy.longFormAudio,
          androidAudioAttributes: const AndroidAudioAttributes(
            contentType: AndroidAudioContentType.music,
            flags: AndroidAudioFlags.none,
            usage: AndroidAudioUsage.media,
          ),
          androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
          androidWillPauseWhenDucked: true,
        ),
      );

      // Handle interruptions (appels, notifications)
      _session!.interruptionEventStream.listen((event) {
        if (event.begin) {
          switch (event.type) {
            case AudioInterruptionType.pause:
            case AudioInterruptionType.duck:
            case AudioInterruptionType.unknown:
              pause();
              break;
          }
        } else {
          // Interruption ended
          if (event.type == AudioInterruptionType.pause && isPlaying.value) {
            play();
          }
        }
      });

      // Handle becoming noisy (débranchement casque)
      _session!.becomingNoisyEventStream.listen((_) {
        pause();
      });

      _audioSessionInitialized = true;
    } catch (e) {
      // Continue sans audio session si erreur
    }
  }

  /// ============================================================
  /// PLAYER STREAM LISTENERS (SYNCHRONISATION TEMPS RÉEL)
  /// ============================================================

  void _setupPlayerListeners() {
    // Player state changes (playing/paused)
    _playerStateSub = player.playerStateStream.listen((state) {
      final playing = state.playing;
      final processing = state.processingState;

      isPlaying.value = playing;
      isBuffering.value = processing == ja.ProcessingState.buffering;

      // Sync to MediaSession
      _syncPlaybackStateToMediaSession();
      _syncPlaybackNotification().ignore();

      // Handle track completion
      if (processing == ja.ProcessingState.completed) {
        _onTrackCompleted();
      }
    }, onError: (e) => error.value = 'Player state error: $e');

    // Position updates (250ms par défaut)
    _positionSub = player.positionStream.listen((pos) {
      position.value = pos;
      // Sync to MediaSession pour notification
      _syncPositionToMediaSession(pos);
    }, onError: (e) => error.value = 'Position error: $e');

    // Duration updates
    _durationSub = player.durationStream.listen((dur) {
      if (dur != null && dur != duration.value) {
        duration.value = dur;
        _syncDurationToMediaSession(dur);
      }
    }, onError: (e) => error.value = 'Duration error: $e');

    // Processing state
    _processingStateSub = player.processingStateStream.listen((state) {
      isLoading.value = state == ja.ProcessingState.loading;
    }, onError: (e) => error.value = 'Processing state error: $e');
  }

  /// ============================================================
  /// MEDIA SESSION SYNC (Notifications système)
  /// ============================================================

  void _syncPlaybackStateToMediaSession() {
    final showFullControls =
        UserSettingsService.instance.notificationControls.value;
    final controls = showFullControls
        ? _getMediaControls(isPlaying.value)
        : [isPlaying.value ? MediaControl.pause : MediaControl.play];
    final processingState = _mapProcessingState(player.processingState);

    playbackState.add(
      PlaybackState(
        controls: controls,
        systemActions: showFullControls
            ? const {
                MediaAction.seek,
                MediaAction.seekForward,
                MediaAction.seekBackward,
                MediaAction.fastForward,
                MediaAction.rewind,
                MediaAction.setRating,
              }
            : const {MediaAction.seek},
        androidCompactActionIndices: showFullControls
            ? [0, 1, 2]
            : [0], // prev+play+next or play only
        playing: isPlaying.value,
        processingState: processingState,
        updatePosition: position.value,
        bufferedPosition: player.bufferedPosition,
        speed: speed.value,
      ),
    );
  }

  void _syncPositionToMediaSession(Duration pos) {
    playbackState.add(playbackState.value.copyWith(updatePosition: pos));
  }

  void _syncDurationToMediaSession(Duration dur) {
    if (currentTrack.value != null) {
      mediaItem.add(_createMediaItem(currentTrack.value!, dur));
    }
  }

  void _updateMediaSessionState() {
    playbackState.add(
      PlaybackState(
        controls: [MediaControl.play],
        systemActions: const {MediaAction.seek},
        processingState: AudioProcessingState.idle,
      ),
    );
  }

  /// ============================================================
  /// CORE PLAYBACK CONTROLS (override BaseAudioHandler)
  /// ============================================================

  @override
  Future<void> play() async {
    try {
      await player.play();
      HapticService().tap();
    } catch (e) {
      error.value = 'Play error: $e';
    }
  }

  @override
  Future<void> pause() async {
    try {
      await player.pause();
      HapticService().tap();
    } catch (e) {
      error.value = 'Pause error: $e';
    }
  }

  Future<void> playPause() async {
    if (isPlaying.value) {
      await pause();
    } else {
      await play();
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
  Future<void> seek(Duration position) async {
    try {
      await player.seek(position);
    } catch (e) {
      error.value = 'Seek error: $e';
    }
  }

  Future<void> seekToRelative(Duration offset) async {
    final newPos = position.value + offset;
    final clamped = newPos.isNegative
        ? Duration.zero
        : newPos > duration.value
        ? duration.value
        : newPos;
    await seek(clamped);
  }

  @override
  Future<void> skipToNext() async => next();

  @override
  Future<void> skipToPrevious() async => previous();

  /// AVRCP fast-forward button (Bluetooth headsets / car systems)
  @override
  Future<void> fastForward() async =>
      seekToRelative(const Duration(seconds: 10));

  /// AVRCP rewind button (Bluetooth headsets / car systems)
  @override
  Future<void> rewind() async {
    final target = position.value - const Duration(seconds: 10);
    await seek(target.isNegative ? Duration.zero : target);
  }

  /// Heart / rating button in system notification (Android 10+)
  @override
  Future<void> setRating(Rating rating, [Map<String, dynamic>? extras]) async {
    if (currentTrack.value == null) return;
    await PlayHistoryService().toggleFavorite(currentTrack.value!.id);
  }

  /// ============================================================
  /// QUEUE NAVIGATION
  /// ============================================================

  Future<void> next() async {
    if (_queue.isEmpty) return;

    HapticService().light();

    if (isShuffled.value) {
      _currentIndex = _getRandomIndex();
    } else if (_currentIndex < _queue.length - 1) {
      _currentIndex++;
    } else if (playbackMode.value == PlaybackMode.repeatAll) {
      _currentIndex = 0; // Loop
    } else {
      return; // End of queue
    }

    await _playCurrentTrack();
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;

    HapticService().light();

    // Si > 3 secondes, recommencer la piste
    if (position.value.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }

    if (_currentIndex > 0) {
      _currentIndex--;
    } else if (playbackMode.value == PlaybackMode.repeatAll) {
      _currentIndex = _queue.length - 1; // Loop
    } else {
      return;
    }

    await _playCurrentTrack();
  }

  /// ============================================================
  /// SHUFFLE & REPEAT
  /// ============================================================

  void toggleShuffle() {
    isShuffled.value = !isShuffled.value;

    if (isShuffled.value) {
      // Sauvegarder queue originale
      _originalQueue.clear();
      _originalQueue.addAll(_queue);

      // Shuffle en gardant la piste actuelle en position 0
      if (_currentIndex < _queue.length) {
        final current = _queue[_currentIndex];
        final others = _queue.where((t) => t.id != current.id).toList()
          ..shuffle();

        _queue
          ..clear()
          ..add(current)
          ..addAll(others);
        _currentIndex = 0;
      }

      setShuffleMode(AudioServiceShuffleMode.all);
    } else {
      // Restaurer l'ordre original
      if (_currentIndex < _queue.length) {
        final currentId = _queue[_currentIndex].id;
        _queue.clear();
        _queue.addAll(_originalQueue);
        _currentIndex = _queue.indexWhere((t) => t.id == currentId);
        if (_currentIndex < 0) _currentIndex = 0;
      }

      setShuffleMode(AudioServiceShuffleMode.none);
    }

    _updateQueueInMediaSession();
  }

  void toggleRepeat() {
    switch (playbackMode.value) {
      case PlaybackMode.normal:
        playbackMode.value = PlaybackMode.repeatAll;
        repeatMode.value = RepeatMode.all;
        setRepeatMode(AudioServiceRepeatMode.all);
        break;
      case PlaybackMode.repeatAll:
        playbackMode.value = PlaybackMode.repeatOne;
        repeatMode.value = RepeatMode.one;
        setRepeatMode(AudioServiceRepeatMode.one);
        break;
      case PlaybackMode.repeatOne:
        playbackMode.value = PlaybackMode.normal;
        repeatMode.value = RepeatMode.off;
        setRepeatMode(AudioServiceRepeatMode.none);
        break;
      case PlaybackMode.shuffle:
        // Sortir du shuffle mode
        playbackMode.value = PlaybackMode.normal;
        repeatMode.value = RepeatMode.off;
        isShuffled.value = false;
        setShuffleMode(AudioServiceShuffleMode.none);
        setRepeatMode(AudioServiceRepeatMode.none);
        break;
    }
    HapticService().tap();
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    // Déjà géré par toggleRepeat
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    // Déjà géré par toggleShuffle
  }

  /// ============================================================
  /// TRACK LOADING
  /// ============================================================

  Future<void> playSong(Song song) async {
    final track = TrackEntity(
      id: song.id,
      title: song.title,
      artist: song.artist,
      album: song.album,
      path: song.filePath,
      duration: Duration(milliseconds: song.duration),
      coverUrl: song.albumArt.isNotEmpty ? song.albumArt : null,
    );
    await playTrack(track);
  }

  Future<void> playTrack(
    TrackEntity track, {
    List<TrackEntity>? queue,
    int startIndex = 0,
  }) async {
    try {
      error.value = null;
      isLoading.value = true;

      // Setup queue
      _queue.clear();
      if (queue != null && queue.isNotEmpty) {
        _queue.addAll(queue);
        _currentIndex = queue.indexWhere((t) => t.id == track.id);
        if (_currentIndex < 0) {
          _currentIndex = startIndex.clamp(0, queue.length - 1);
        }
      } else {
        _queue.add(track);
        _currentIndex = 0;
      }

      // Save for shuffle
      _originalQueue.clear();
      _originalQueue.addAll(_queue);

      await _playCurrentTrack();
    } catch (e) {
      error.value = 'Failed to play: $e';
      isLoading.value = false;
    }
  }

  Future<void> _playCurrentTrack() async {
    if (_currentIndex >= _queue.length) return;

    final track = _queue[_currentIndex];
    currentTrack.value = track;
    position.value = Duration.zero;
    duration.value = Duration.zero;
    mediaItem.add(_createMediaItem(track));

    try {
      // Load audio
      final audioSource = ja.AudioSource.uri(
        Uri.parse(track.path),
        tag: _createMediaItem(track),
      );

      await player.setAudioSource(audioSource);
      final resolvedDuration = player.duration ?? track.duration;
      if (resolvedDuration > Duration.zero) {
        duration.value = resolvedDuration;
        _syncDurationToMediaSession(resolvedDuration);
      }
      await player.play();
      isLoading.value = false;

      // Update queue in MediaSession
      _updateQueueInMediaSession();

      // Record play in history (async, non-blocking)
      PlayHistoryService().recordPlayById(track.id);

      // Estimate BPM
      _estimateBpm(track);

      _syncPlaybackNotification().ignore();
    } catch (e) {
      error.value = 'Failed to load audio: $e';
      isLoading.value = false;
    }
  }

  void _onTrackCompleted() {
    switch (playbackMode.value) {
      case PlaybackMode.repeatOne:
        player.seek(Duration.zero).then((_) => player.play());
        break;
      case PlaybackMode.normal:
        if (_currentIndex < _queue.length - 1) {
          next();
        } else {
          stop();
        }
        break;
      case PlaybackMode.repeatAll:
      case PlaybackMode.shuffle:
        next();
        break;
    }
  }

  /// ============================================================
  /// QUEUE MANAGEMENT
  /// ============================================================

  void setQueue(List<TrackEntity> tracks, {int initialIndex = 0}) {
    _queue.clear();
    _queue.addAll(tracks);
    _currentIndex = initialIndex.clamp(0, tracks.length - 1);
    _originalQueue.clear();
    _originalQueue.addAll(tracks);
    _updateQueueInMediaSession();
  }

  void addToQueue(TrackEntity track) {
    _queue.add(track);
    _originalQueue.add(track);
    _updateQueueInMediaSession();
  }

  void addNext(TrackEntity track) {
    if (_currentIndex < _queue.length) {
      _queue.insert(_currentIndex + 1, track);
      _originalQueue.add(track);
      _updateQueueInMediaSession();
    } else {
      addToQueue(track);
    }
  }

  void removeFromQueue(int index) {
    if (index >= 0 && index < _queue.length && index != _currentIndex) {
      final track = _queue.removeAt(index);
      _originalQueue.removeWhere((t) => t.id == track.id);
      if (index < _currentIndex) _currentIndex--;
      _updateQueueInMediaSession();
    }
  }

  void clearQueue() {
    _queue.clear();
    _originalQueue.clear();
    _currentIndex = 0;
    queue.add([]);
  }

  void _updateQueueInMediaSession() {
    final mediaItems = _queue.map((t) => _createMediaItem(t)).toList();
    super.queue.add(mediaItems);
  }

  /// ============================================================
  /// VOLUME & SPEED
  /// ============================================================

  Future<void> setVolume(double vol) async {
    volume.value = vol.clamp(0.0, 1.0);
    await player.setVolume(volume.value);
  }

  @override
  Future<void> setSpeed(double speed) async {
    this.speed.value = speed.clamp(0.25, 2.0);
    await player.setSpeed(this.speed.value);
  }

  /// ============================================================
  /// VISUALIZATION SIMULATION
  /// ============================================================

  void _startVisualizerSimulation() {
    _visualizerTimer?.cancel();
    _visualizerTimer = Timer.periodic(
      const Duration(milliseconds: 16), // ~60fps
      (timer) {
        if (!isPlaying.value) {
          _decayWaveform();
          return;
        }
        _generateWaveform();
      },
    );
  }

  void _generateWaveform() {
    final random = math.Random();
    final time = DateTime.now().millisecondsSinceEpoch / 1000;
    final progress = duration.value.inMilliseconds > 0
        ? position.value.inMilliseconds / duration.value.inMilliseconds
        : 0.0;
    final sectionMultiplier = 0.8 + (progress * 0.4);

    for (int i = 0; i < 64; i++) {
      final freq = i / 64;

      // Base signal
      double value = 0.1 + 0.2 * (1 - freq);

      // Variation temporelle
      value += 0.1 * math.sin(time * 2 + i * 0.2);
      value += 0.05 * math.sin(time * 4 + i * 0.5);

      // Beat pulse sur basses
      final beatPulse = math.sin(beatPhase.value * 2 * math.pi) * 0.15;
      if (freq < 0.3) value += beatPulse * (1 - freq * 3);

      // Energy level
      value += _energyLevel * 0.2 * random.nextDouble() * sectionMultiplier;

      _fftBuffer[i] = value.clamp(0.0, 1.0);
    }

    waveformData.value = List.from(_fftBuffer);

    // Intensity bands
    bassIntensity.value = _fftBuffer.sublist(0, 8).reduce((a, b) => a + b) / 8;
    midIntensity.value =
        _fftBuffer.sublist(16, 32).reduce((a, b) => a + b) / 16;
    trebleIntensity.value =
        _fftBuffer.sublist(48, 64).reduce((a, b) => a + b) / 16;
    amplitude.value = _fftBuffer.reduce((a, b) => a + b) / _fftBuffer.length;
  }

  void _decayWaveform() {
    for (int i = 0; i < _fftBuffer.length; i++) {
      _fftBuffer[i] *= 0.95;
    }
    waveformData.value = List.from(_fftBuffer);
    bassIntensity.value *= 0.95;
    midIntensity.value *= 0.95;
    trebleIntensity.value *= 0.95;
    amplitude.value *= 0.95;
  }

  void _startBeatTimer() {
    _beatTimer?.cancel();
    _beatTimer = Timer.periodic(const Duration(milliseconds: 25), (timer) {
      // Advance beat phase
      final beatDuration = 60.0 / bpm.value;
      beatPhase.value = (beatPhase.value + 0.025 / beatDuration) % 1.0;

      // Energy level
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

    // Estimate par genre
    final genre = track.genre?.toLowerCase() ?? '';
    bpm.value = switch (genre) {
      _ when genre.contains('techno') || genre.contains('trance') => 128,
      _ when genre.contains('house') => 124,
      _ when genre.contains('dubstep') || genre.contains('trap') => 140,
      _ when genre.contains('hip-hop') || genre.contains('rap') => 90,
      _ when genre.contains('classical') => 100,
      _ when genre.contains('compas') || genre.contains('zouk') => 120,
      _ => 120, // Default
    };
  }

  int _getRandomIndex() {
    if (_queue.length <= 1) return 0;
    int newIndex;
    do {
      newIndex = DateTime.now().millisecond % _queue.length;
    } while (newIndex == _currentIndex);
    return newIndex;
  }

  /// ============================================================
  /// HELPERS
  /// ============================================================

  MediaItem _createMediaItem(TrackEntity track, [Duration? dur]) {
    Uri? artUri;
    final coverPath = track.coverPath;
    final coverUrl = track.coverUrl;
    final coverSource = (coverPath != null && coverPath.isNotEmpty)
        ? coverPath
        : (coverUrl != null && coverUrl.isNotEmpty ? coverUrl : null);
    if (coverSource != null) {
      // Local file paths must use Uri.file() to produce a valid file:// URI
      // Remote URLs use Uri.parse() directly
      artUri = coverSource.startsWith('http')
          ? Uri.parse(coverSource)
          : Uri.file(coverSource);
    }
    return MediaItem(
      id: track.id,
      title: track.title,
      artist: track.artist,
      album: track.album,
      duration: dur ?? track.duration,
      artUri: artUri,
    );
  }

  Future<void> _syncPlaybackNotification() async {
    final track = currentTrack.value;
    if (track == null) return;
    await NotificationService().updatePlaybackNotification(
      title: track.title,
      artist: track.artist,
      isPlaying: isPlaying.value,
      coverPath: _resolveTrackCoverPath(track),
    );
  }

  String? _resolveTrackCoverPath(TrackEntity track) {
    final coverPath = track.coverPath;
    if (coverPath != null && coverPath.isNotEmpty) {
      return coverPath;
    }
    final coverUrl = track.coverUrl;
    if (coverUrl == null || coverUrl.isEmpty) {
      return null;
    }
    return coverUrl.startsWith('http') ? null : coverUrl;
  }

  List<MediaControl> _getMediaControls(bool playing) {
    return [
      MediaControl.skipToPrevious,
      playing ? MediaControl.pause : MediaControl.play,
      MediaControl.skipToNext,
    ];
  }

  AudioProcessingState _mapProcessingState(ja.ProcessingState state) {
    return switch (state) {
      ja.ProcessingState.idle => AudioProcessingState.idle,
      ja.ProcessingState.loading => AudioProcessingState.loading,
      ja.ProcessingState.buffering => AudioProcessingState.buffering,
      ja.ProcessingState.ready => AudioProcessingState.ready,
      ja.ProcessingState.completed => AudioProcessingState.completed,
    };
  }

  /// ============================================================
  /// GETTERS
  /// ============================================================

  // Return unmodifiable list of TrackEntity (not MediaItem)
  List<TrackEntity> get trackQueue => List.unmodifiable(_queue);
  int get currentQueueIndex => _currentIndex;
  int get queueLength => _queue.length;
  bool get hasNext =>
      _currentIndex < _queue.length - 1 ||
      playbackMode.value != PlaybackMode.normal;
  bool get hasPrevious =>
      _currentIndex > 0 ||
      playbackMode.value != PlaybackMode.normal ||
      position.value.inSeconds > 3;

  double get progressPercent {
    if (duration.value.inMilliseconds == 0) return 0;
    return position.value.inMilliseconds / duration.value.inMilliseconds;
  }

  String get formattedPosition => _formatDuration(position.value);
  String get formattedDuration => _formatDuration(duration.value);
  String get formattedTimeRemaining =>
      _formatDuration(duration.value - position.value);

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

  /// Streams pour Riverpod/Bloc
  Stream<Duration> get positionStream => player.positionStream;
  Stream<Duration?> get durationStream => player.durationStream;
  Stream<ja.PlayerState> get playerStateStream => player.playerStateStream;

  /// ============================================================
  /// DISPOSE
  /// ============================================================

  /// Dispose the service - call this on app shutdown
  Future<void> dispose() async {
    UserSettingsService.instance.notificationControls.removeListener(
      _syncPlaybackStateToMediaSession,
    );
    _visualizerTimer?.cancel();
    _beatTimer?.cancel();

    await _playerStateSub?.cancel();
    await _positionSub?.cancel();
    await _durationSub?.cancel();
    await _processingStateSub?.cancel();

    await player.dispose();
    _player = null;

    // Dispose ValueNotifiers
    isPlaying.dispose();
    isLoading.dispose();
    isBuffering.dispose();
    position.dispose();
    duration.dispose();
    volume.dispose();
    speed.dispose();
    error.dispose();
    playbackMode.dispose();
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
    _instance = null;
  }
}

/// Extension pour conversion Song → TrackEntity
extension SongToTrackExtension on Song {
  TrackEntity toTrackEntity() => TrackEntity(
    id: id,
    title: title,
    artist: artist,
    album: album,
    path: filePath,
    duration: Duration(milliseconds: duration),
    coverUrl: albumArt.isNotEmpty ? albumArt : null,
  );
}

/// Extension pour conversion TrackEntity → Song
extension TrackToSongExtension on TrackEntity {
  Song toSong() => Song(
    id: id,
    title: title,
    artist: artist,
    album: album,
    albumArt: coverUrl ?? '',
    duration: duration.inMilliseconds,
    filePath: path,
    genre: genre ?? 'Unknown',
    addedDate: DateTime.now(),
    lastPlayed: DateTime.now(),
  );
}

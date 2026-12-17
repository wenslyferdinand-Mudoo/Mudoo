import 'dart:async';
import '../core/debug_console.dart';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import '../../models/audio_model.dart' show Song, PlaybackMode;

/// ============================================
/// AUDIO PLAYER HANDLER - Background Service
/// ============================================
/// Handler pour audio_service permettant la lecture
/// en arrière-plan avec contrôles système

class AudioPlayerHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer _player = AudioPlayer();

  // Playlist et état
  final List<Song> _playlist = [];
  int _currentIndex = -1;

  // Contrôleurs de stream
  final _playlistController = StreamController<List<Song>>.broadcast();
  final _currentIndexController = StreamController<int>.broadcast();
  final _playbackModeController = StreamController<PlaybackMode>.broadcast();

  PlaybackMode _playbackMode = PlaybackMode.normal;
  bool _isShuffle = false;

  // Streams publics
  Stream<List<Song>> get playlistStream => _playlistController.stream;
  Stream<int> get currentIndexStream => _currentIndexController.stream;
  Stream<PlaybackMode> get playbackModeStream => _playbackModeController.stream;

  AudioPlayerHandler() {
    _init();
  }

  void _init() {
    // Écouter les changements de l'état du player
    _player.playerStateStream.listen((state) {
      final playing = state.playing;
      playbackState.add(
        playbackState.value.copyWith(
          playing: playing,
          processingState: _mapProcessingState(state.processingState),
          controls: _getControls(playing),
        ),
      );
    });

    // Position
    _player.positionStream.listen((position) {
      playbackState.add(playbackState.value.copyWith(updatePosition: position));
    });

    // Durée
    _player.durationStream.listen((duration) {
      if (duration != null) {
        final song = currentSong;
        if (song != null) {
          mediaItem.add(_createMediaItem(song, duration));
        }
      }
    });

    // Événement de completion
    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        _onSongComplete();
      }
    });
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async {
    if (_playlist.isEmpty) return;

    if (_isShuffle) {
      _currentIndex = _getRandomIndex();
    } else {
      _currentIndex = (_currentIndex + 1) % _playlist.length;
    }

    await _playCurrentSong();
  }

  @override
  Future<void> skipToPrevious() async {
    if (_playlist.isEmpty) return;

    _currentIndex = (_currentIndex - 1 + _playlist.length) % _playlist.length;
    await _playCurrentSong();
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _playlist.length) return;
    _currentIndex = index;
    await _playCurrentSong();
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    _isShuffle = shuffleMode == AudioServiceShuffleMode.all;
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    switch (repeatMode) {
      case AudioServiceRepeatMode.none:
        _playbackMode = PlaybackMode.normal;
        break;
      case AudioServiceRepeatMode.one:
        _playbackMode = PlaybackMode.repeatOne;
        break;
      case AudioServiceRepeatMode.all:
        _playbackMode = PlaybackMode.repeatAll;
        break;
      case AudioServiceRepeatMode.group:
        _playbackMode = PlaybackMode.repeatAll;
        break;
    }
    _playbackModeController.add(_playbackMode);
  }

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  Future<void> setVolume(double volume) => _player.setVolume(volume);

  // ==========================================
  // METHODES PUBLIQUES
  // ==========================================

  /// Jouer une chanson spécifique
  Future<void> playSong(Song song) async {
    await _setSong(song);
    await play();
  }

  /// Définir une playlist
  void setPlaylist(List<Song> songs, {int initialIndex = 0}) {
    _playlist.clear();
    _playlist.addAll(songs);
    _currentIndex = initialIndex.clamp(0, _playlist.length - 1);
    _playlistController.add(List.unmodifiable(_playlist));

    // Mettre à jour la queue pour audio_service
    queue.add(_playlist.map((s) => _createMediaItem(s)).toList());
  }

  /// Ajouter à la playlist
  void addToPlaylist(Song song) {
    _playlist.add(song);
    _playlistController.add(List.unmodifiable(_playlist));
    queue.add(_playlist.map((s) => _createMediaItem(s)).toList());
  }

  /// Supprimer de la playlist
  void removeFromPlaylist(int index) {
    if (index < 0 || index >= _playlist.length) return;

    if (index == _currentIndex) {
      stop();
    }

    _playlist.removeAt(index);
    if (index < _currentIndex) {
      _currentIndex--;
    }

    _playlistController.add(List.unmodifiable(_playlist));
    queue.add(_playlist.map((s) => _createMediaItem(s)).toList());
  }

  /// Mode de lecture
  void setPlaybackMode(PlaybackMode mode) {
    _playbackMode = mode;
    _playbackModeController.add(mode);

    // Mettre à jour les flags audio_service
    switch (mode) {
      case PlaybackMode.repeatOne:
        setRepeatMode(AudioServiceRepeatMode.one);
        break;
      case PlaybackMode.repeatAll:
        setRepeatMode(AudioServiceRepeatMode.all);
        break;
      case PlaybackMode.shuffle:
        setShuffleMode(AudioServiceShuffleMode.all);
        break;
      default:
        setRepeatMode(AudioServiceRepeatMode.none);
        setShuffleMode(AudioServiceShuffleMode.none);
    }
  }

  /// Getters
  Song? get currentSong =>
      _currentIndex >= 0 && _currentIndex < _playlist.length
      ? _playlist[_currentIndex]
      : null;

  List<Song> get playlist => List.unmodifiable(_playlist);
  int get currentIndex => _currentIndex;
  PlaybackMode get playbackMode => _playbackMode;
  bool get isPlaying => _player.playing;
  Duration get position => _player.position;
  Duration? get duration => _player.duration;
  AudioPlayer get player => _player;

  // ==========================================
  // HELPERS PRIVÉS
  // ==========================================

  Future<void> _setSong(Song song) async {
    try {
      await _player.setAudioSource(AudioSource.uri(Uri.file(song.filePath)));

      // Mettre à jour mediaItem pour les notifications
      mediaItem.add(_createMediaItem(song));
    } catch (e) {
      DebugConsole().error('Error setting song: $e');
    }
  }

  Future<void> _playCurrentSong() async {
    if (_currentIndex < 0 || _currentIndex >= _playlist.length) return;

    final song = _playlist[_currentIndex];
    await _setSong(song);
    await play();
    _currentIndexController.add(_currentIndex);
  }

  void _onSongComplete() {
    switch (_playbackMode) {
      case PlaybackMode.repeatOne:
        _player.seek(Duration.zero);
        play();
        break;
      case PlaybackMode.normal:
        if (_currentIndex < _playlist.length - 1) {
          skipToNext();
        } else {
          stop();
        }
        break;
      case PlaybackMode.repeatAll:
      case PlaybackMode.shuffle:
        skipToNext();
        break;
    }
  }

  int _getRandomIndex() {
    if (_playlist.length <= 1) return 0;
    int newIndex;
    do {
      newIndex = DateTime.now().millisecond % _playlist.length;
    } while (newIndex == _currentIndex);
    return newIndex;
  }

  MediaItem _createMediaItem(Song song, [Duration? duration]) {
    return MediaItem(
      id: song.id,
      title: song.title,
      artist: song.artist,
      album: song.album,
      duration: duration ?? Duration(milliseconds: song.durationMs),
      artUri: song.albumArt.isNotEmpty ? Uri.file(song.albumArt) : null,
    );
  }

  AudioProcessingState _mapProcessingState(ProcessingState state) {
    switch (state) {
      case ProcessingState.idle:
        return AudioProcessingState.idle;
      case ProcessingState.loading:
        return AudioProcessingState.loading;
      case ProcessingState.buffering:
        return AudioProcessingState.buffering;
      case ProcessingState.ready:
        return AudioProcessingState.ready;
      case ProcessingState.completed:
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

  void dispose() {
    _player.dispose();
    _playlistController.close();
    _currentIndexController.close();
    _playbackModeController.close();
  }
}

/// Modes de lecture - Importé depuis audio_model.dart
// enum PlaybackMode {
//   normal,
//   repeatOne,
//   repeatAll,
//   shuffle,
// }

/// Extension pour compatibilité avec l'ancien modèle
/// Song.duration est déjà en millisecondes (int)
extension SongExtension on Song {
  int get durationMs => duration;
}

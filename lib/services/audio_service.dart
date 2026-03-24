import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/audio_model.dart';

/// Service de gestion audio pour Mudoo
/// Gère la lecture, la pause, le volume, et la file d'attente
class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  // État du lecteur
  PlayerState _playerState = const PlayerState();
  final StreamController<PlayerState> _stateController = StreamController<PlayerState>.broadcast();
  
  // Contrôleurs pour la gestion du temps
  Timer? _positionTimer;
  int _currentPosition = 0;
  
  // File d'attente
  List<Song> _queue = [];
  int _queueIndex = 0;
  
  // Getters
  PlayerState get currentState => _playerState;
  Stream<PlayerState> get stateStream => _stateController.stream;
  List<Song> get queue => List.unmodifiable(_queue);
  int get queueIndex => _queueIndex;
  Song? get currentSong => _playerState.currentSong;
  PlaybackState get playbackState => _playerState.playbackState;
  double get volume => _playerState.volume;
  PlaybackMode get playbackMode => _playerState.playbackMode;

  /// Initialiser le service audio
  Future<void> initialize() async {
    try {
      // Initialisation des ressources audio
      developer.log('AudioService initialisé');
      _updateState();
    } catch (e) {
      developer.log('Erreur lors de l\'initialisation d\'AudioService: $e');
    }
  }

  /// Jouer une chanson spécifique
  Future<void> playSong(Song song, {List<Song>? queue, int? startIndex}) async {
    try {
      // Mettre à jour la file d'attente si fournie
      if (queue != null) {
        _queue = List.from(queue);
        _queueIndex = startIndex ?? 0;
      }

      // Mettre à jour l'état du lecteur
      _playerState = _playerState.copyWith(
        currentSong: song,
        playbackState: PlaybackState.playing,
        currentPosition: 0,
        duration: song.duration,
        isLiked: song.isFavorite,
      );

      // Démarrer le timer de position
      _startPositionTimer();
      
      // Simuler la lecture (remplacer par implémentation réelle)
      developer.log('Lecture de: ${song.title}');
      
      _updateState();
    } catch (e) {
      developer.log('Erreur lors de la lecture: $e');
      _playerState = _playerState.copyWith(playbackState: PlaybackState.error);
      _updateState();
    }
  }

  /// Mettre en pause la lecture
  void pause() {
    if (_playerState.playbackState == PlaybackState.playing) {
      _playerState = _playerState.copyWith(playbackState: PlaybackState.paused);
      _stopPositionTimer();
      _updateState();
    }
  }

  /// Reprendre la lecture
  void resume() {
    if (_playerState.playbackState == PlaybackState.paused) {
      _playerState = _playerState.copyWith(playbackState: PlaybackState.playing);
      _startPositionTimer();
      _updateState();
    }
  }

  /// Arrêter la lecture
  void stop() {
    _playerState = _playerState.copyWith(
      playbackState: PlaybackState.stopped,
      currentPosition: 0,
    );
    _stopPositionTimer();
    _updateState();
  }

  /// Passer à la chanson suivante
  void next() {
    if (_queue.isEmpty) return;

    switch (_playerState.playbackMode) {
      case PlaybackMode.repeatOne:
        // Rejouer la même chanson
        if (_playerState.currentSong != null) {
          playSong(_playerState.currentSong!);
        }
        break;
        
      case PlaybackMode.repeatAll:
        _queueIndex = (_queueIndex + 1) % _queue.length;
        playSong(_queue[_queueIndex]);
        break;
        
      case PlaybackMode.shuffle:
        if (_queue.length > 1) {
          int newIndex;
          do {
            newIndex = DateTime.now().millisecondsSinceEpoch % _queue.length;
          } while (newIndex == _queueIndex);
          _queueIndex = newIndex;
          playSong(_queue[_queueIndex]);
        }
        break;
        
      case PlaybackMode.normal:
        if (_queueIndex < _queue.length - 1) {
          _queueIndex++;
          playSong(_queue[_queueIndex]);
        } else {
          stop();
        }
        break;
    }
  }

  /// Passer à la chanson précédente
  void previous() {
    if (_queue.isEmpty) return;

    if (_currentPosition > 3000) {
      // Si on est à plus de 3 secondes, revenir au début
      seekTo(0);
    } else {
      // Sinon, passer à la chanson précédente
      switch (_playerState.playbackMode) {
        case PlaybackMode.repeatOne:
          seekTo(0);
          break;
          
        case PlaybackMode.repeatAll:
          _queueIndex = (_queueIndex - 1 + _queue.length) % _queue.length;
          playSong(_queue[_queueIndex]);
          break;
          
        case PlaybackMode.shuffle:
          if (_queue.length > 1) {
            int newIndex;
            do {
              newIndex = DateTime.now().millisecondsSinceEpoch % _queue.length;
            } while (newIndex == _queueIndex);
            _queueIndex = newIndex;
            playSong(_queue[_queueIndex]);
          }
          break;
          
        case PlaybackMode.normal:
          if (_queueIndex > 0) {
            _queueIndex--;
            playSong(_queue[_queueIndex]);
          } else {
            seekTo(0);
          }
          break;
      }
    }
  }

  /// Changer la position de lecture
  void seekTo(int position) {
    _currentPosition = position;
    _playerState = _playerState.copyWith(currentPosition: position);
    _updateState();
  }

  /// Changer le volume
  void setVolume(double volume) {
    _playerState = _playerState.copyWith(volume: volume.clamp(0.0, 1.0));
    _updateState();
  }

  /// Changer le mode de lecture
  void setPlaybackMode(PlaybackMode mode) {
    _playerState = _playerState.copyWith(playbackMode: mode);
    _updateState();
  }

  /// Ajouter des chansons à la file d'attente
  void addToQueue(List<Song> songs) {
    _queue.addAll(songs);
    _updateState();
  }

  /// Vider la file d'attente
  void clearQueue() {
    _queue.clear();
    _queueIndex = 0;
    _updateState();
  }

  /// Supprimer une chanson de la file d'attente
  void removeFromQueue(int index) {
    if (index >= 0 && index < _queue.length) {
      _queue.removeAt(index);
      if (index < _queueIndex) {
        _queueIndex--;
      } else if (index == _queueIndex) {
        if (_queue.isEmpty) {
          stop();
        } else {
          _queueIndex = _queueIndex.clamp(0, _queue.length - 1);
          playSong(_queue[_queueIndex]);
        }
      }
      _updateState();
    }
  }

  /// Aimer/Ne plus aimer la chanson actuelle
  void toggleLike() {
    if (_playerState.currentSong != null) {
      _playerState = _playerState.copyWith(
        isLiked: !_playerState.isLiked,
      );
      _updateState();
    }
  }

  /// Scanner les fichiers audio locaux
  Future<List<Song>> scanLocalFiles() async {
    try {
      final List<Song> songs = [];
      
      // Obtenir le répertoire de musique
      Directory? musicDir;
      if (Platform.isAndroid) {
        musicDir = await getExternalStorageDirectory();
      } else if (Platform.isIOS) {
        musicDir = await getApplicationDocumentsDirectory();
      }

      if (musicDir != null) {
        // Simuler le scan (remplacer par implémentation réelle)
        songs.addAll(_generateSampleSongs());
      }

      return songs;
    } catch (e) {
      developer.log('Erreur lors du scan des fichiers: $e');
      return [];
    }
  }

  /// Obtenir des chansons recommandées basées sur les préférences
  Future<List<Song>> getRecommendedSongs() async {
    // Simuler des recommandations (remplacer par IA réelle)
    return _generateSampleSongs().take(10).toList();
  }

  /// Démarrer le timer de position
  void _startPositionTimer() {
    _stopPositionTimer();
    _positionTimer = Timer.periodic(const Duration(milliseconds: 200), (timer) {
      if (_playerState.playbackState == PlaybackState.playing) {
        _currentPosition += 200;
        
        if (_currentPosition >= _playerState.duration) {
          next();
        } else {
          _playerState = _playerState.copyWith(currentPosition: _currentPosition);
          _updateState();
        }
      }
    });
  }

  /// Arrêter le timer de position
  void _stopPositionTimer() {
    _positionTimer?.cancel();
    _positionTimer = null;
  }

  /// Mettre à jour l'état et notifier les écouteurs
  void _updateState() {
    if (!_stateController.isClosed) {
      _stateController.add(_playerState);
    }
  }

  /// Générer des chansons d'exemple pour la démo
  List<Song> _generateSampleSongs() {
    final now = DateTime.now();
    return [
      Song(
        id: '1',
        title: 'Midnight Dreams',
        artist: 'Luna Echo',
        album: 'Nocturne',
        albumArt: 'assets/images/album1.jpg',
        duration: 240000, // 4 minutes
        filePath: '/music/midnight_dreams.mp3',
        genre: 'Electronic',
        year: 2023,
        rating: 4.5,
        playCount: 1250,
        isFavorite: true,
        addedDate: now,
        lastPlayed: now.subtract(const Duration(hours: 2)),
        tags: ['chill', 'electronic', 'night'],
      ),
      Song(
        id: '2',
        title: 'Golden Hour',
        artist: 'Sunset Boulevard',
        album: 'California Dreams',
        albumArt: 'assets/images/album2.jpg',
        duration: 180000, // 3 minutes
        filePath: '/music/golden_hour.mp3',
        genre: 'Pop',
        year: 2023,
        rating: 4.2,
        playCount: 890,
        isFavorite: false,
        addedDate: now.subtract(const Duration(days: 1)),
        lastPlayed: now.subtract(const Duration(days: 1)),
        tags: ['pop', 'summer', 'upbeat'],
      ),
      Song(
        id: '3',
        title: 'Urban Jungle',
        artist: 'City Lights',
        album: 'Metropolitan',
        albumArt: 'assets/images/album3.jpg',
        duration: 210000, // 3.5 minutes
        filePath: '/music/urban_jungle.mp3',
        genre: 'Hip-Hop',
        year: 2023,
        rating: 4.7,
        playCount: 2100,
        isFavorite: true,
        addedDate: now.subtract(const Duration(days: 2)),
        lastPlayed: now.subtract(const Duration(hours: 6)),
        tags: ['hip-hop', 'urban', 'beat'],
      ),
      Song(
        id: '4',
        title: 'Ocean Waves',
        artist: 'Coastal Dreams',
        album: 'Serenity',
        albumArt: 'assets/images/album4.jpg',
        duration: 300000, // 5 minutes
        filePath: '/music/ocean_waves.mp3',
        genre: 'Ambient',
        year: 2023,
        rating: 4.0,
        playCount: 567,
        isFavorite: false,
        addedDate: now.subtract(const Duration(days: 3)),
        lastPlayed: now.subtract(const Duration(days: 1)),
        tags: ['ambient', 'relaxing', 'nature'],
      ),
      Song(
        id: '5',
        title: 'Neon Nights',
        artist: 'Synthwave Masters',
        album: 'Retro Future',
        albumArt: 'assets/images/album5.jpg',
        duration: 195000, // 3.25 minutes
        filePath: '/music/neon_nights.mp3',
        genre: 'Electronic',
        year: 2023,
        rating: 4.6,
        playCount: 1540,
        isFavorite: true,
        addedDate: now.subtract(const Duration(days: 4)),
        lastPlayed: now.subtract(const Duration(hours: 12)),
        tags: ['synthwave', 'retro', '80s'],
      ),
    ];
  }

  /// Libérer les ressources
  void dispose() {
    _stopPositionTimer();
    _stateController.close();
  }
}

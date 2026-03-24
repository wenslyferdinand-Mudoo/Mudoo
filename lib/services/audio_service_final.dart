import 'dart:async';
import 'package:just_audio/just_audio.dart';
import '../models/audio_model.dart';

/// Service de gestion audio pour la lecture de fichiers audio
/// Utilise just_audio pour la lecture et des streams pour l'état
class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  // Instance du lecteur audio
  final AudioPlayer _player = AudioPlayer();
  
  // Playlist actuelle
  List<Song> _playlist = [];
  int _currentIndex = 0;
  
  // États du lecteur
  Song? _currentSong;
  bool _isPlaying = false;
  bool _isLoading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  
  // Contrôleurs de stream
  final StreamController<Song?> _currentSongController = 
      StreamController<Song?>.broadcast();
  final StreamController<bool> _playingController = 
      StreamController<bool>.broadcast();
  final StreamController<bool> _loadingController = 
      StreamController<bool>.broadcast();
  final StreamController<Duration> _positionController = 
      StreamController<Duration>.broadcast();
  final StreamController<Duration> _durationController = 
      StreamController<Duration>.broadcast();
  final StreamController<String> _errorController = 
      StreamController<String>.broadcast();

  // Getters pour les streams
  Stream<Song?> get currentSongStream => _currentSongController.stream;
  Stream<bool> get playingStream => _playingController.stream;
  Stream<bool> get loadingStream => _loadingController.stream;
  Stream<Duration> get positionStream => _positionController.stream;
  Stream<Duration> get durationStream => _durationController.stream;
  Stream<String> get errorStream => _errorController.stream;

  // Getters pour l'état actuel
  Song? get currentSong => _currentSong;
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  Duration get position => _position;
  Duration get duration => _duration;
  List<Song> get playlist => List.unmodifiable(_playlist);
  int get currentIndex => _currentIndex;

  /// Initialiser le service audio
  Future<void> initialize() async {
    try {
      // Écouter les changements d'état du lecteur
      _player.playerStateStream.listen((state) {
        _isPlaying = state.playing;
        _playingController.add(_isPlaying);
        
        if (state.processingState == ProcessingState.loading ||
            state.processingState == ProcessingState.buffering) {
          _isLoading = true;
          _loadingController.add(_isLoading);
        } else {
          _isLoading = false;
          _loadingController.add(_isLoading);
        }
      });

      // Écouter les changements de position
      _player.positionStream.listen((position) {
        _position = position;
        _positionController.add(_position);
      });

      // Écouter les changements de durée
      _player.durationStream.listen((duration) {
        if (duration != null) {
          _duration = duration;
          _durationController.add(_duration);
        }
      });

      // Écouter les erreurs
      _player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.idle && 
            _currentSong != null) {
          _errorController.add('Erreur lors de la lecture audio');
        }
      });

      print('AudioService initialisé avec succès');
    } catch (e) {
      _errorController.add('Erreur d\'initialisation: $e');
      print('Erreur lors de l\'initialisation d\'AudioService: $e');
    }
  }

  /// Jouer un fichier audio spécifique
  Future<void> playAudio(Song song) async {
    try {
      _isLoading = true;
      _loadingController.add(_isLoading);

      // Créer une source audio depuis le chemin du fichier
      final source = AudioSource.uri(Uri.parse(song.filePath));
      
      // Jouer l'audio
      await _player.setAudioSource(source);
      
      // Mettre à jour l'état
      _currentSong = song;
      _currentSongController.add(_currentSong);
      
      await _player.play();
      
      print('Lecture de: ${song.title}');
    } catch (e) {
      _isLoading = false;
      _loadingController.add(_isLoading);
      _errorController.add('Erreur de lecture: $e');
      print('Erreur lors de la lecture de ${song.title}: $e');
    }
  }

  /// Mettre en pause la lecture
  Future<void> pauseAudio() async {
    try {
      await _player.pause();
      print('Audio mis en pause');
    } catch (e) {
      _errorController.add('Erreur lors de la pause: $e');
      print('Erreur lors de la pause: $e');
    }
  }

  /// Arrêter la lecture
  Future<void> stopAudio() async {
    try {
      await _player.stop();
      _currentSong = null;
      _currentSongController.add(_currentSong);
      _position = Duration.zero;
      _positionController.add(_position);
      print('Audio arrêté');
    } catch (e) {
      _errorController.add('Erreur lors de l\'arrêt: $e');
      print('Erreur lors de l\'arrêt: $e');
    }
  }

  /// Reprendre la lecture
  Future<void> resumeAudio() async {
    try {
      await _player.play();
      print('Reprise de la lecture');
    } catch (e) {
      _errorController.add('Erreur lors de la reprise: $e');
      print('Erreur lors de la reprise: $e');
    }
  }

  /// Passer à la chanson suivante
  Future<void> skipNext() async {
    try {
      if (_playlist.isEmpty) {
        _errorController.add('Aucune playlist disponible');
        return;
      }

      if (_currentIndex < _playlist.length - 1) {
        _currentIndex++;
        await playAudio(_playlist[_currentIndex]);
      } else {
        // Fin de la playlist, arrêter la lecture
        await stopAudio();
        print('Fin de la playlist atteinte');
      }
    } catch (e) {
      _errorController.add('Erreur lors du passage suivant: $e');
      print('Erreur lors du passage suivant: $e');
    }
  }

  /// Passer à la chanson précédente
  Future<void> skipPrevious() async {
    try {
      if (_playlist.isEmpty) {
        _errorController.add('Aucune playlist disponible');
        return;
      }

      if (_currentIndex > 0) {
        _currentIndex--;
        await playAudio(_playlist[_currentIndex]);
      } else {
        // Début de la playlist, rejouer la chanson actuelle
        if (_currentSong != null) {
          await playAudio(_currentSong!);
        }
      }
    } catch (e) {
      _errorController.add('Erreur lors du passage précédent: $e');
      print('Erreur lors du passage précédent: $e');
    }
  }

  /// Obtenir la chanson actuelle
  Song? getCurrentAudio() {
    return _currentSong;
  }

  /// Obtenir la playlist actuelle
  List<Song> getPlaylist() {
    return List.unmodifiable(_playlist);
  }

  /// Définir une nouvelle playlist
  Future<void> setPlaylist(List<Song> playlist, {int startIndex = 0}) async {
    try {
      _playlist = List.from(playlist);
      _currentIndex = startIndex.clamp(0, _playlist.length - 1);
      
      if (_playlist.isNotEmpty) {
        await playAudio(_playlist[_currentIndex]);
      }
      
      print('Playlist définie avec ${_playlist.length} chansons');
    } catch (e) {
      _errorController.add('Erreur lors de la définition de la playlist: $e');
      print('Erreur lors de la définition de la playlist: $e');
    }
  }

  /// Ajouter des chansons à la playlist
  void addToPlaylist(List<Song> songs) {
    _playlist.addAll(songs);
    print('${songs.length} chansons ajoutées à la playlist');
  }

  /// Supprimer une chanson de la playlist
  void removeFromPlaylist(int index) {
    if (index >= 0 && index < _playlist.length) {
      final removedSong = _playlist[index];
      _playlist.removeAt(index);
      
      // Ajuster l'index courant si nécessaire
      if (index < _currentIndex) {
        _currentIndex--;
      } else if (index == _currentIndex && _playlist.isNotEmpty) {
        _currentIndex = _currentIndex.clamp(0, _playlist.length - 1);
      }
      
      print('Chanson supprimée: ${removedSong.title}');
    }
  }

  /// Vider la playlist
  void clearPlaylist() {
    _playlist.clear();
    _currentIndex = 0;
    print('Playlist vidée');
  }

  /// Changer la position de lecture
  Future<void> seekTo(Duration position) async {
    try {
      await _player.seek(position);
      print('Position changée à: ${position.inSeconds}s');
    } catch (e) {
      _errorController.add('Erreur lors du changement de position: $e');
      print('Erreur lors du changement de position: $e');
    }
  }

  /// Définir le volume (0.0 à 1.0)
  Future<void> setVolume(double volume) async {
    try {
      final clampedVolume = volume.clamp(0.0, 1.0);
      await _player.setVolume(clampedVolume);
      print('Volume défini à: ${(clampedVolume * 100).toInt()}%');
    } catch (e) {
      _errorController.add('Erreur lors du changement de volume: $e');
      print('Erreur lors du changement de volume: $e');
    }
  }

  /// Activer/Désactiver le mode boucle
  Future<void> setLoopMode(LoopMode mode) async {
    try {
      await _player.setLoopMode(mode);
      print('Mode boucle défini à: $mode');
    } catch (e) {
      _errorController.add('Erreur lors du changement du mode boucle: $e');
      print('Erreur lors du changement du mode boucle: $e');
    }
  }

  /// Activer/Désactiver le mode aléatoire
  Future<void> setShuffleModeEnabled(bool enabled) async {
    try {
      await _player.setShuffleModeEnabled(enabled);
      print('Mode aléatoire: ${enabled ? "activé" : "désactivé"}');
    } catch (e) {
      _errorController.add('Erreur lors du changement du mode aléatoire: $e');
      print('Erreur lors du changement du mode aléatoire: $e');
    }
  }

  /// Obtenir la progression de lecture (0.0 à 1.0)
  double get progress {
    if (_duration.inMilliseconds == 0) return 0.0;
    return _position.inMilliseconds / _duration.inMilliseconds;
  }

  /// Formater la durée actuelle
  String get formattedPosition {
    return _formatDuration(_position);
  }

  /// Formater la durée totale
  String get formattedDuration {
    return _formatDuration(_duration);
  }

  /// Formater une durée en MM:SS ou HH:MM:SS
  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
             '${minutes.toString().padLeft(2, '0')}:'
             '${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:'
             '${seconds.toString().padLeft(2, '0')}';
    }
  }

  /// Libérer les ressources
  void dispose() {
    _player.dispose();
    _currentSongController.close();
    _playingController.close();
    _loadingController.close();
    _positionController.close();
    _durationController.close();
    _errorController.close();
    print('AudioService disposé');
  }
}

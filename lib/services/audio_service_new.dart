// cspell:disable
// ARCHIVED — remplacé par audio_service_final.dart (production)
// Conservé pour historique uniquement. Ne pas importer.
// ignore_for_file: unused_import, dead_code
import 'dart:async';
import 'package:just_audio/just_audio.dart';
import '../models/audio_model_new.dart';
import '../core/logger.dart';

/// Service de gestion audio pour la lecture de fichiers audio
/// Utilise just_audio pour la lecture et des streams pour l'état
class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  // Instance du lecteur audio
  final AudioPlayer _player = AudioPlayer();

  // Playlist actuelle
  List<AudioModel> _playlist = [];
  int _currentIndex = 0;

  // États du lecteur
  AudioModel? _currentAudio;
  bool _isPlaying = false;
  bool _isLoading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  // Contrôleurs de stream
  final StreamController<AudioModel?> _currentAudioController =
      StreamController<AudioModel?>.broadcast();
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
  Stream<AudioModel?> get currentAudioStream => _currentAudioController.stream;
  Stream<bool> get playingStream => _playingController.stream;
  Stream<bool> get loadingStream => _loadingController.stream;
  Stream<Duration> get positionStream => _positionController.stream;
  Stream<Duration> get durationStream => _durationController.stream;
  Stream<String> get errorStream => _errorController.stream;

  // Getters pour l'état actuel
  AudioModel? get currentAudio => _currentAudio;
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  Duration get position => _position;
  Duration get duration => _duration;
  List<AudioModel> get playlist => List.unmodifiable(_playlist);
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
            _currentAudio != null) {
          _errorController.add('Erreur lors de la lecture audio');
        }
      });

      Logger.info(
        'AudioService initialisé avec succès',
        'libservicesaudio_service_new',
      );
    } catch (e) {
      _errorController.add('Erreur d\'initialisation: $e');
      Logger.debug(
        'Erreur lors de l\'initialisation d\'AudioService: $e',
        'audio_service_new',
      );
    }
  }

  /// Jouer un fichier audio spécifique
  Future<void> playAudio(AudioModel audio) async {
    try {
      _isLoading = true;
      _loadingController.add(_isLoading);

      // Créer une source audio depuis l'URL
      final source = AudioSource.uri(Uri.parse(audio.url));

      // Jouer l'audio
      await _player.setAudioSource(source);

      // Mettre à jour l'état
      _currentAudio = audio;
      _currentAudioController.add(_currentAudio);

      await _player.play();

      Logger.info('Lecture de: ${audio.title}', 'libservicesaudio_service_new');
    } catch (e) {
      _isLoading = false;
      _loadingController.add(_isLoading);
      _errorController.add('Erreur de lecture: $e');
      Logger.info(
        'Erreur lors de la lecture de ${audio.title}: $e',
        'libservicesaudio_service_new',
      );
    }
  }

  /// Mettre en pause la lecture
  Future<void> pauseAudio() async {
    try {
      await _player.pause();
      Logger.info('Audio mis en pause', 'libservicesaudio_service_new');
    } catch (e) {
      _errorController.add('Erreur lors de la pause: $e');
      Logger.info(
        'Erreur lors de la pause: $e',
        'libservicesaudio_service_new',
      );
    }
  }

  /// Arrêter la lecture
  Future<void> stopAudio() async {
    try {
      await _player.stop();
      _currentAudio = null;
      _currentAudioController.add(_currentAudio);
      _position = Duration.zero;
      _positionController.add(_position);
      Logger.info('Audio arrêté', 'libservicesaudio_service_new');
    } catch (e) {
      _errorController.add('Erreur lors de l\'arrêt: $e');
      Logger.debug('Erreur lors de l\'arrêt: $e', 'audio_service_new');
    }
  }

  /// Reprendre la lecture
  Future<void> resumeAudio() async {
    try {
      await _player.play();
      Logger.info('Reprise de la lecture', 'libservicesaudio_service_new');
    } catch (e) {
      _errorController.add('Erreur lors de la reprise: $e');
      Logger.info(
        'Erreur lors de la reprise: $e',
        'libservicesaudio_service_new',
      );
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
        Logger.info(
          'Fin de la playlist atteinte',
          'libservicesaudio_service_new',
        );
      }
    } catch (e) {
      _errorController.add('Erreur lors du passage suivant: $e');
      Logger.info(
        'Erreur lors du passage suivant: $e',
        'libservicesaudio_service_new',
      );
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
        if (_currentAudio != null) {
          await playAudio(_currentAudio!);
        }
      }
    } catch (e) {
      _errorController.add('Erreur lors du passage précédent: $e');
      Logger.info(
        'Erreur lors du passage précédent: $e',
        'libservicesaudio_service_new',
      );
    }
  }

  /// Obtenir l'audio actuel
  AudioModel? getCurrentAudio() {
    return _currentAudio;
  }

  /// Obtenir la playlist actuelle
  List<AudioModel> getPlaylist() {
    return List.unmodifiable(_playlist);
  }

  /// Définir une nouvelle playlist
  Future<void> setPlaylist(
    List<AudioModel> playlist, {
    int startIndex = 0,
  }) async {
    try {
      _playlist = List.from(playlist);
      _currentIndex = startIndex.clamp(0, _playlist.length - 1);

      if (_playlist.isNotEmpty) {
        await playAudio(_playlist[_currentIndex]);
      }

      Logger.info(
        'Playlist définie avec ${_playlist.length} chansons',
        'libservicesaudio_service_new',
      );
    } catch (e) {
      _errorController.add('Erreur lors de la définition de la playlist: $e');
      Logger.info(
        'Erreur lors de la définition de la playlist: $e',
        'libservicesaudio_service_new',
      );
    }
  }

  /// Ajouter des chansons à la playlist
  void addToPlaylist(List<AudioModel> audios) {
    _playlist.addAll(audios);
    Logger.info(
      '${audios.length} chansons ajoutées à la playlist',
      'libservicesaudio_service_new',
    );
  }

  /// Supprimer une chanson de la playlist
  void removeFromPlaylist(int index) {
    if (index >= 0 && index < _playlist.length) {
      final removedAudio = _playlist[index];
      _playlist.removeAt(index);

      // Ajuster l'index courant si nécessaire
      if (index < _currentIndex) {
        _currentIndex--;
      } else if (index == _currentIndex && _playlist.isNotEmpty) {
        _currentIndex = _currentIndex.clamp(0, _playlist.length - 1);
      }

      Logger.info(
        'Chanson supprimée: ${removedAudio.title}',
        'libservicesaudio_service_new',
      );
    }
  }

  /// Vider la playlist
  void clearPlaylist() {
    _playlist.clear();
    _currentIndex = 0;
    Logger.info('Playlist vidée', 'libservicesaudio_service_new');
  }

  /// Changer la position de lecture
  Future<void> seekTo(Duration position) async {
    try {
      await _player.seek(position);
      Logger.info(
        'Position changée à: ${position.inSeconds}s',
        'libservicesaudio_service_new',
      );
    } catch (e) {
      _errorController.add('Erreur lors du changement de position: $e');
      Logger.info(
        'Erreur lors du changement de position: $e',
        'libservicesaudio_service_new',
      );
    }
  }

  /// Définir le volume (0.0 à 1.0)
  Future<void> setVolume(double volume) async {
    try {
      final clampedVolume = volume.clamp(0.0, 1.0);
      await _player.setVolume(clampedVolume);
      Logger.info(
        'Volume défini à: ${(clampedVolume * 100).toInt()}%',
        'libservicesaudio_service_new',
      );
    } catch (e) {
      _errorController.add('Erreur lors du changement de volume: $e');
      Logger.info(
        'Erreur lors du changement de volume: $e',
        'libservicesaudio_service_new',
      );
    }
  }

  /// Activer/Désactiver le mode boucle
  Future<void> setLoopMode(LoopMode mode) async {
    try {
      await _player.setLoopMode(mode);
      Logger.info(
        'Mode boucle défini à: $mode',
        'libservicesaudio_service_new',
      );
    } catch (e) {
      _errorController.add('Erreur lors du changement du mode boucle: $e');
      Logger.info(
        'Erreur lors du changement du mode boucle: $e',
        'libservicesaudio_service_new',
      );
    }
  }

  /// Activer/Désactiver le mode aléatoire
  Future<void> setShuffleModeEnabled(bool enabled) async {
    try {
      await _player.setShuffleModeEnabled(enabled);
      Logger.info(
        'Mode aléatoire: ${enabled ? "activé" : "désactivé"}',
        'libservicesaudio_service_new',
      );
    } catch (e) {
      _errorController.add('Erreur lors du changement du mode aléatoire: $e');
      Logger.info(
        'Erreur lors du changement du mode aléatoire: $e',
        'libservicesaudio_service_new',
      );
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
    _currentAudioController.close();
    _playingController.close();
    _loadingController.close();
    _positionController.close();
    _durationController.close();
    _errorController.close();
    Logger.info('AudioService disposé', 'libservicesaudio_service_new');
  }
}

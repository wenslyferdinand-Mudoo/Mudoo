import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../models/audio_track.dart';
import '../core/logger.dart';

/// Service d'extraction de métadonnées audio
///
/// Supporte Android et iOS uniquement
/// Formats : MP3, M4A, WAV, AAC, FLAC
///
/// Utilise on_audio_query pour lire les métadonnées du système
class MetadataService {
  static final MetadataService _instance = MetadataService._internal();
  factory MetadataService() => _instance;
  MetadataService._internal();

  final _audioQuery = OnAudioQuery();

  /// Demande les permissions nécessaires
  Future<bool> requestPermissions() async {
    final permission = await _audioQuery.permissionsRequest();
    return permission;
  }

  /// Vérifie si les permissions sont accordées
  Future<bool> checkPermissions() async {
    final permission = await _audioQuery.permissionsStatus();
    return permission;
  }

  /// Extrait les métadonnées d'un fichier audio
  ///
  /// [filePath] : Chemin absolu vers le fichier audio
  /// Retourne un [AudioTrack] ou null si échec
  Future<AudioTrack?> extractMetadata(String filePath) async {
    try {
      // Vérifier que le fichier existe
      final file = File(filePath);
      if (!await file.exists()) {
        return null;
      }

      // Vérifier le format supporté
      if (!AudioTrack.isSupportedFormat(filePath)) {
        return null;
      }

      // Récupérer la taille et date de modification
      final stat = await file.stat();

      // Extraire le titre depuis le nom de fichier
      final fileName = filePath.split('/').last.split('\\').last;
      final title = fileName.substring(
        0,
        fileName.lastIndexOf('.') == -1
            ? fileName.length
            : fileName.lastIndexOf('.'),
      );

      // Convertir en AudioTrack avec métadonnées basiques
      return AudioTrack(
        id: AudioTrack.generateId(filePath),
        path: filePath,
        title: title,
        artist: 'Unknown Artist',
        album: 'Unknown Album',
        durationMs: 0, // Sera mis à jour lors de la lecture
        fileSize: stat.size,
        lastModified: stat.modified,
        hasEmbeddedArt: false,
      );
    } catch (e) {
      if (kDebugMode) {
        Logger.info(
          r'Erreur extraction métadonnées pour $filePath: $e',
          r'lib\services\metadata_service',
        );
      }
      return null;
    }
  }

  /// Extrait les métadonnées de manière synchrone (pour Isolate)
  ///
  /// [filePath] : Chemin absolu vers le fichier audio
  /// Retourne un [AudioTrack] ou null si échec
  AudioTrack? extractMetadataSync(String filePath) {
    try {
      // Vérifier que le fichier existe
      final file = File(filePath);
      if (!file.existsSync()) {
        return null;
      }

      // Vérifier le format supporté
      if (!AudioTrack.isSupportedFormat(filePath)) {
        return null;
      }

      // Récupérer la taille et date de modification
      final stat = file.statSync();

      // Extraire le titre depuis le nom de fichier
      final fileName = filePath.split('/').last.split('\\').last;
      final title = fileName.substring(
        0,
        fileName.lastIndexOf('.') == -1
            ? fileName.length
            : fileName.lastIndexOf('.'),
      );

      // Convertir en AudioTrack avec métadonnées basiques
      return AudioTrack(
        id: AudioTrack.generateId(filePath),
        path: filePath,
        title: title,
        artist: 'Unknown Artist',
        album: 'Unknown Album',
        durationMs: 0,
        fileSize: stat.size,
        lastModified: stat.modified,
        hasEmbeddedArt: false,
      );
    } catch (e) {
      if (kDebugMode) {
        Logger.info(
          'Erreur extraction sync pour $filePath: $e',
          'lib\services\metadata_service',
        );
      }
      return null;
    }
  }

  /// Extrait les métadonnées de plusieurs fichiers (batch)
  ///
  /// [filePaths] : Liste des chemins de fichiers
  /// Retourne une liste de [AudioTrack] valides
  Future<List<AudioTrack>> extractMetadataBatch(List<String> filePaths) async {
    final tracks = <AudioTrack>[];

    for (final path in filePaths) {
      final track = await extractMetadata(path);
      if (track != null) {
        tracks.add(track);
      }
    }

    return tracks;
  }

  /// Extrait les métadonnées de plusieurs fichiers en parallèle avec Isolates
  ///
  /// [filePaths] : Liste des chemins
  /// [batchSize] : Nombre de fichiers traités en parallèle
  Future<List<AudioTrack>> extractMetadataBatchIsolate(
    List<String> filePaths, {
    int batchSize = 10,
  }) async {
    final tracks = <AudioTrack>[];

    // Traiter par lots pour éviter de surcharger la mémoire
    for (var i = 0; i < filePaths.length; i += batchSize) {
      final batch = filePaths.sublist(
        i,
        i + batchSize > filePaths.length ? filePaths.length : i + batchSize,
      );

      // Utiliser compute pour traiter en parallèle
      final batchTracks = await compute(_processBatchSync, batch);
      tracks.addAll(batchTracks);
    }

    return tracks;
  }

  /// Fonction statique pour compute (doit être top-level ou static)
  static List<AudioTrack> _processBatchSync(List<String> filePaths) {
    final service = MetadataService();
    final tracks = <AudioTrack>[];

    for (final path in filePaths) {
      try {
        final track = service.extractMetadataSync(path);
        if (track != null) {
          tracks.add(track);
        }
      } catch (e) {
        // Ignorer les erreurs silencieusement dans l'isolate
      }
    }

    return tracks;
  }

  /// Récupère toutes les chansons depuis la bibliothèque système
  ///
  /// Utilise on_audio_query pour obtenir les métadonnées complètes
  Future<List<AudioTrack>> querySystemLibrary() async {
    try {
      // Vérifier les permissions
      final hasPermission = await requestPermissions();
      if (!hasPermission) {
        if (kDebugMode) {
          Logger.info(
            'Permissions refusées pour accéder à la bibliothèque musicale',
            'lib\services\metadata_service',
          );
        }
        return [];
      }

      // Récupérer toutes les chansons
      final songs = await _audioQuery.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );

      // Convertir en AudioTrack
      return songs.map((song) => _convertSongModelToAudioTrack(song)).toList();
    } catch (e) {
      if (kDebugMode) {
        Logger.info(
          'Erreur lors de la requête système: $e',
          'lib\services\metadata_service',
        );
      }
      return [];
    }
  }

  /// Convertit un SongModel (on_audio_query) en AudioTrack
  AudioTrack _convertSongModelToAudioTrack(SongModel song) {
    return AudioTrack(
      id: song.id.toString(),
      path: song.data,
      title: song.title,
      artist: song.artist ?? 'Unknown Artist',
      album: song.album ?? 'Unknown Album',
      albumArtist: song.artist, // Utiliser artist comme albumArtist
      durationMs: song.duration ?? 0,
      trackNumber: song.track,
      year: null, // SongModel n'a pas de year directement
      genre: song.genre,
      composer: null, // SongModel n'a pas de composer
      fileSize: song.size,
      lastModified: song.dateModified != null
          ? DateTime.fromMillisecondsSinceEpoch(song.dateModified!)
          : null,
      albumArtPath: song.albumId?.toString(),
      hasEmbeddedArt: song.albumId != null,
    );
  }

  /// Récupère l'art d'album pour une piste
  ///
  /// Retourne les données binaires de l'image ou null
  Future<List<int>?> getAlbumArt(String albumId, {int size = 200}) async {
    try {
      final art = await _audioQuery.queryArtwork(
        int.parse(albumId),
        ArtworkType.ALBUM,
        format: ArtworkFormat.JPEG,
        size: size,
        quality: 100,
      );
      return art;
    } catch (e) {
      if (kDebugMode) {
        Logger.info(
          'Erreur récupération artwork: $e',
          'lib\services\metadata_service',
        );
      }
      return null;
    }
  }

  /// Ferme le service et libère les ressources
  void dispose() {
    // Nettoyage si nécessaire
  }
}

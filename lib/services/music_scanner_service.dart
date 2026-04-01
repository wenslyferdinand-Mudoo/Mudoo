import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../models/audio_track.dart';
import 'metadata_service.dart';
import '../core/logger.dart';

/// Service de scan récursif de musique avec support Isolate
///
/// Compatible Android et iOS uniquement
/// Supporte les formats : .mp3, .m4a, .wav, .aac, .flac
class MusicScannerService {
  static final MusicScannerService _instance = MusicScannerService._internal();
  factory MusicScannerService() => _instance;
  MusicScannerService._internal();

  final _metadataService = MetadataService();

  /// Stream pour suivre la progression du scan
  final _progressController = StreamController<ScanProgress>.broadcast();
  Stream<ScanProgress> get progressStream => _progressController.stream;

  bool _isScanning = false;
  bool get isScanning => _isScanning;

  /// Scan récursif d'un répertoire
  ///
  /// [directoryPath] : Chemin du répertoire à scanner
  /// [useIsolate] : Utiliser Isolate pour les gros dossiers (recommandé pour >100 fichiers)
  /// Retourne la liste des pistes trouvées
  Future<List<AudioTrack>> scanDirectory(
    String directoryPath, {
    bool useIsolate = true,
  }) async {
    if (_isScanning) {
      throw StateError('Un scan est déjà en cours');
    }

    _isScanning = true;
    _progressController.add(ScanProgress(0, 0, 0, 'Démarrage du scan...'));

    try {
      // Collecter tous les chemins de fichiers audio
      final filePaths = await _collectAudioFiles(directoryPath);

      if (filePaths.isEmpty) {
        _progressController.add(
          ScanProgress(0, 0, 0, 'Aucun fichier audio trouvé'),
        );
        return [];
      }

      _progressController.add(
        ScanProgress(
          0,
          filePaths.length,
          0,
          '${filePaths.length} fichiers trouvés, extraction des métadonnées...',
        ),
      );

      // Extraire les métadonnées
      List<AudioTrack> tracks;
      if (useIsolate && filePaths.length > 50) {
        tracks = await _scanWithIsolate(filePaths);
      } else {
        tracks = await _scanNormally(filePaths);
      }

      _progressController.add(
        ScanProgress(
          filePaths.length,
          filePaths.length,
          tracks.length,
          'Scan terminé : ${tracks.length} pistes chargées',
        ),
      );

      return tracks;
    } catch (e) {
      if (kDebugMode) {
        Logger.info(
          'Erreur lors du scan: $e',
          'libservicesmusic_scanner_service',
        );
      }
      _progressController.add(ScanProgress(0, 0, 0, 'Erreur: $e'));
      rethrow;
    } finally {
      _isScanning = false;
    }
  }

  /// Scan les répertoires musicaux par défaut du système
  ///
  /// Android : /storage/emulated/0/Music, /sdcard/Music
  /// iOS : Documents/Music
  Future<List<AudioTrack>> scanDefaultMusicDirectories({
    bool useIsolate = true,
  }) async {
    final directories = await _getDefaultMusicDirectories();
    final allTracks = <AudioTrack>[];

    for (final dir in directories) {
      if (await dir.exists()) {
        try {
          final tracks = await scanDirectory(dir.path, useIsolate: useIsolate);
          allTracks.addAll(tracks);
        } catch (e) {
          if (kDebugMode) {
            Logger.info(
              'Erreur scan ${dir.path}: $e',
              'libservicesmusic_scanner_service',
            );
          }
        }
      }
    }

    return allTracks;
  }

  /// Collecte récursivement tous les fichiers audio
  Future<List<String>> _collectAudioFiles(String directoryPath) async {
    final directory = Directory(directoryPath);
    if (!await directory.exists()) {
      return [];
    }

    final audioFiles = <String>[];

    await for (final entity in directory.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is File && AudioTrack.isSupportedFormat(entity.path)) {
        audioFiles.add(entity.path);
      }
    }

    return audioFiles;
  }

  /// Scan normal sans Isolate
  Future<List<AudioTrack>> _scanNormally(List<String> filePaths) async {
    final tracks = <AudioTrack>[];
    var processedCount = 0;

    for (final path in filePaths) {
      try {
        final track = await _metadataService.extractMetadata(path);
        if (track != null) {
          tracks.add(track);
        }
      } catch (e) {
        if (kDebugMode) {
          Logger.info(
            'Erreur extraction $path: $e',
            'libservicesmusic_scanner_service',
          );
        }
      }

      processedCount++;
      if (processedCount % 10 == 0) {
        _progressController.add(
          ScanProgress(
            processedCount,
            filePaths.length,
            tracks.length,
            'Traitement... ($processedCount/${filePaths.length})',
          ),
        );
      }
    }

    return tracks;
  }

  /// Scan avec Isolate pour meilleure performance
  Future<List<AudioTrack>> _scanWithIsolate(List<String> filePaths) async {
    final results = <AudioTrack>[];

    // Diviser les fichiers en lots
    const batchSize = 10;
    final batches = <List<String>>[];
    for (var i = 0; i < filePaths.length; i += batchSize) {
      batches.add(
        filePaths.sublist(
          i,
          i + batchSize > filePaths.length ? filePaths.length : i + batchSize,
        ),
      );
    }

    var completedBatches = 0;

    for (final batch in batches) {
      try {
        // Utiliser compute pour chaque lot
        final batchTracks = await compute(_scanBatchWorker, batch);
        results.addAll(batchTracks);

        completedBatches++;
        final processed = completedBatches * batchSize;
        _progressController.add(
          ScanProgress(
            processed > filePaths.length ? filePaths.length : processed,
            filePaths.length,
            results.length,
            'Traitement en parallèle... (${results.length} pistes)',
          ),
        );
      } catch (e) {
        if (kDebugMode) {
          Logger.info(
            'Erreur batch compute: $e',
            'libservicesmusic_scanner_service',
          );
        }
      }
    }

    return results;
  }

  /// Fonction worker top-level pour isolate (compute)
  static List<AudioTrack> _scanBatchWorker(List<String> filePaths) {
    final service = MetadataService();
    final tracks = <AudioTrack>[];

    for (final path in filePaths) {
      try {
        // Note: MetadataService dans un isolate doit être créé ici
        // car les instances singleton ne traversent pas les isolates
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

  /// Obtient les répertoires musicaux par défaut
  Future<List<Directory>> _getDefaultMusicDirectories() async {
    final directories = <Directory>[];

    // Répertoire de l'application
    final appDir = await getApplicationDocumentsDirectory();
    directories.add(Directory('${appDir.path}/Music'));

    // Sur Android, ajouter les répertoires système
    if (Platform.isAndroid) {
      directories.add(Directory('/storage/emulated/0/Music'));
      directories.add(Directory('/sdcard/Music'));
      directories.add(Directory('/storage/emulated/0/Download'));
    }

    return directories.where((d) => d.existsSync()).toList();
  }

  /// Annule le scan en cours
  void cancelScan() {
    _isScanning = false;
    _progressController.add(ScanProgress(0, 0, 0, 'Scan annulé'));
  }

  /// Libère les ressources
  void dispose() {
    _progressController.close();
    _metadataService.dispose();
  }
}

/// Classe représentant la progression du scan
class ScanProgress {
  final int processed;
  final int total;
  final int found;
  final String message;

  ScanProgress(this.processed, this.total, this.found, this.message);

  double get percentage => total > 0 ? (processed / total) * 100 : 0;

  @override
  String toString() =>
      'ScanProgress($processed/$total, $found trouvés, $message)';
}

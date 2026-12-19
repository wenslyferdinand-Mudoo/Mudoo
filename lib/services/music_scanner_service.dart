// cspell:disable
import 'dart:async';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../models/audio_track.dart';
import 'metadata_service.dart';
import '../core/logger.dart';
import '../core/services/notification_service.dart';

// ============================================================
// MUSIC SCANNER SERVICE — Mudoo
// ============================================================
// Scanne la totalité du téléphone :
//   • Musique standard (Music, Download, Documents)
//   • WhatsApp Audio / WhatsApp Business Audio
//   • Enregistreurs vocaux (tous OEMs : Samsung, Xiaomi,
//     Huawei, OPPO/Realme…)
//   • Bluetooth reçu
//   • Sonneries / Alarmes / Notifications
//   • Podcasts / Livres audio
//   • Carte SD externe (découverte dynamique)
// Progression en % en temps réel + notification système.
// ============================================================

class ScanDiagnosticSnapshot {
  final int filesFound;
  final int aliasesIgnored;
  final int resolvedPathDifferences;

  const ScanDiagnosticSnapshot({
    required this.filesFound,
    required this.aliasesIgnored,
    required this.resolvedPathDifferences,
  });

  static const empty = ScanDiagnosticSnapshot(
    filesFound: 0,
    aliasesIgnored: 0,
    resolvedPathDifferences: 0,
  );
}

class MusicScannerService {
  static final MusicScannerService _instance = MusicScannerService._internal();
  factory MusicScannerService() => _instance;
  MusicScannerService._internal();

  final _metadataService = MetadataService();

  int _pathResolutionSamplesLogged = 0;
  int _diagnosticFilesFound = 0;
  int _diagnosticAliasesIgnored = 0;
  int _diagnosticResolvedPathDifferences = 0;

  ScanDiagnosticSnapshot get lastDiagnosticSnapshot => ScanDiagnosticSnapshot(
    filesFound: _diagnosticFilesFound,
    aliasesIgnored: _diagnosticAliasesIgnored,
    resolvedPathDifferences: _diagnosticResolvedPathDifferences,
  );

  final _progressController = StreamController<ScanProgress>.broadcast();
  Stream<ScanProgress> get progressStream => _progressController.stream;

  bool _isScanning = false;
  bool get isScanning => _isScanning;

  // ─────────────────────────────────────────────────────────
  // PUBLIC — Scan complet de l'appareil
  // ─────────────────────────────────────────────────────────

  /// Scanne TOUS les emplacements audio connus sur l'appareil.
  ///
  /// Phase 1 — Découverte : collecte tous les chemins de fichiers
  ///            depuis l'ensemble des répertoires audio connus.
  /// Phase 2 — Extraction : lit les métadonnées avec pourcentage
  ///            de progression en temps réel (0 → 100 %).
  ///
  /// Envoie une notification système pendant et après le scan.
  Future<List<AudioTrack>> scanAllAudio({bool useIsolate = true}) async {
    if (_isScanning) return [];
    _isScanning = true;
    _diagnosticFilesFound = 0;
    _diagnosticAliasesIgnored = 0;
    _diagnosticResolvedPathDifferences = 0;

    try {
      // ── Phase 1 : Découverte des dossiers et fichiers ────
      _emit(0, 0, 0, 'Recherche des dossiers audio sur l\'appareil…');

      final allDirs = await _getAllAudioDirectories();
      _emit(
        0,
        0,
        0,
        'Collecte des fichiers (${allDirs.length} dossiers analysés)…',
      );

      final seenPaths = <String>{};
      final seenAliasFingerprints = <String>{};
      final filePaths = <String>[];

      for (final dir in allDirs) {
        final files = await _collectAudioFiles(
          dir.path,
          seenPaths: seenPaths,
          seenAliasFingerprints: seenAliasFingerprints,
        );
        filePaths.addAll(files);
        if (files.isNotEmpty) {
          _emit(
            filePaths.length,
            0,
            0,
            'Collecte… ${filePaths.length} fichier${filePaths.length > 1 ? 's' : ''} trouvé${filePaths.length > 1 ? 's' : ''}',
          );
        }
      }

      if (filePaths.isEmpty) {
        _emit(0, 0, 0, 'Aucun fichier audio trouvé sur l\'appareil');
        return [];
      }

      // ── Phase 2 : Extraction des métadonnées ─────────────
      _emit(
        0,
        filePaths.length,
        0,
        '${filePaths.length} fichiers trouvés — extraction des métadonnées…',
      );
      await NotificationService().showScanProgress(
        0,
        message: '0 % — ${filePaths.length} fichiers à analyser',
        percentage: 0,
      );

      final List<AudioTrack> tracks;
      if (useIsolate && filePaths.length > 50) {
        tracks = await _extractWithIsolate(filePaths);
      } else {
        tracks = await _extractNormally(filePaths);
      }

      // ── Phase 3 : Terminé ─────────────────────────────────
      final label = tracks.length > 1 ? 'pistes chargées' : 'piste chargée';
      _emit(
        filePaths.length,
        filePaths.length,
        tracks.length,
        'Scan terminé — ${tracks.length} $label',
      );
      await NotificationService().showScanCompleted(tracks.length);

      return tracks;
    } catch (e) {
      Logger.error('MusicScannerService.scanAllAudio: $e');
      _emit(0, 0, 0, 'Erreur lors du scan : $e');
      return [];
    } finally {
      _isScanning = false;
    }
  }

  /// Scan d'un répertoire unique (usage ciblé).
  Future<List<AudioTrack>> scanDirectory(
    String directoryPath, {
    bool useIsolate = true,
  }) async {
    if (_isScanning) return [];
    _isScanning = true;

    try {
      _emit(0, 0, 0, 'Démarrage du scan de $directoryPath…');
      final filePaths = await _collectAudioFiles(directoryPath);

      if (filePaths.isEmpty) {
        _emit(0, 0, 0, 'Aucun fichier audio trouvé');
        return [];
      }

      _emit(
        0,
        filePaths.length,
        0,
        '${filePaths.length} fichiers trouvés, extraction…',
      );

      final tracks = useIsolate && filePaths.length > 50
          ? await _extractWithIsolate(filePaths)
          : await _extractNormally(filePaths);

      _emit(
        filePaths.length,
        filePaths.length,
        tracks.length,
        'Terminé : ${tracks.length} pistes',
      );
      return tracks;
    } catch (e) {
      Logger.error('MusicScannerService.scanDirectory: $e');
      _emit(0, 0, 0, 'Erreur : $e');
      rethrow;
    } finally {
      _isScanning = false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // PRIVATE — Répertoires audio (complet)
  // ─────────────────────────────────────────────────────────

  Future<List<Directory>> _getAllAudioDirectories() async {
    final seen = <String>{};
    final candidates = <String>[];

    void add(String path) {
      if (seen.add(path)) candidates.add(path);
    }

    // ── Répertoire documents de l'application ──────────────
    try {
      final appDoc = await getApplicationDocumentsDirectory();
      add('${appDoc.path}/Music');
    } catch (_) {}

    if (!Platform.isAndroid) {
      return _existingDirs(candidates);
    }

    const e0 = '/storage/emulated/0';

    // ── Musique & téléchargements standard ─────────────────
    for (final p in [
      '$e0/Music',
      '$e0/Download',
      '$e0/Downloads',
    ]) {
      add(p);
    }

    // ── WhatsApp Audio ──────────────────────────────────────
    for (final p in [
      '$e0/WhatsApp/Media/WhatsApp Audio',
      '$e0/Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Audio',
    ]) {
      add(p);
    }

    // ── WhatsApp Business Audio ─────────────────────────────
    for (final p in [
      '$e0/WhatsApp Business/Media/WhatsApp Business Audio',
      '$e0/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/WhatsApp Business Audio',
    ]) {
      add(p);
    }

    // ── Enregistreurs vocaux (tous OEMs) ───────────────────
    for (final p in [
      '$e0/Recordings',
      '$e0/Recording',
      '$e0/VoiceRecorder',
      '$e0/Voice Recorder',
      '$e0/SoundRecorder',
      '$e0/AudioRecorder',
      '$e0/VoiceMemos',
      '$e0/CallRecordings',
      '$e0/Call Recordings',
      '$e0/PhoneRecord',
      // Samsung
      '$e0/Voice Recorder',
      // Xiaomi / MIUI
      '$e0/MIUI/Recorder',
      // Huawei
      '$e0/Sounds',
      '$e0/Recorder',
      // OPPO / Realme
      '$e0/ColorOS/Recorder',
      // OnePlus
      '$e0/OnePlus/Recorder',
    ]) {
      add(p);
    }

    // ── Bluetooth reçu ─────────────────────────────────────
    add('$e0/Bluetooth');

    // ── Sonneries / Alarmes / Notifications ────────────────
    for (final p in ['$e0/Ringtones', '$e0/Alarms', '$e0/Notifications']) {
      add(p);
    }

    // ── Podcasts / Livres audio ────────────────────────────
    for (final p in [
      '$e0/Podcasts',
      '$e0/Audiobooks',
      '$e0/Audiobook',
      '$e0/Books',
    ]) {
      add(p);
    }

    // ── Documents ──────────────────────────────────────────
    add('$e0/Documents');

    // ── Carte SD externe (découverte dynamique) ────────────
    try {
      final storageDir = Directory('/storage');
      if (storageDir.existsSync()) {
        await for (final entity in storageDir.list()) {
          if (entity is Directory) {
            final name = entity.path.split('/').last;
            if (name != 'emulated' && name != 'self') {
              for (final sub in [
                '',
                '/Music',
                '/Download',
                '/Downloads',
                '/WhatsApp/Media/WhatsApp Audio',
                '/Recordings',
              ]) {
                add('${entity.path}$sub');
              }
            }
          }
        }
      }
    } catch (_) {}

    return _existingDirs(candidates);
  }

  /// Retourne uniquement les dossiers qui existent physiquement.
  List<Directory> _existingDirs(List<String> paths) {
    final result = <Directory>[];
    final seenCanonicalPaths = <String>{};
    for (final candidate in paths) {
      try {
        final directory = Directory(candidate);
        if (!directory.existsSync()) continue;
        final resolved = directory.resolveSymbolicLinksSync();
        final normalized = _normalizePath(resolved);
        if (seenCanonicalPaths.add(normalized)) {
          result.add(Directory(normalized));
        }
      } on FileSystemException {
        // Keep the original directory when the platform denies resolution.
        final normalized = _normalizePath(candidate);
        if (seenCanonicalPaths.add(normalized)) {
          result.add(Directory(normalized));
        }
      } catch (_) {}
    }
    return result;
  }

  String _normalizePath(String value) {
    return p.normalize(value.replaceAll(String.fromCharCode(92), '/'));
  }

  /// Reconcile only known Android storage aliases. Do not lowercase paths:
  /// Android storage can be case-sensitive and Music/music may be distinct.
  String _knownStorageAliasPath(String value) {
    final normalized = _normalizePath(value);
    const aliases = <String, String>{
      '/sdcard': '/storage/emulated/0',
      '/mnt/sdcard': '/storage/emulated/0',
      '/storage/self/primary': '/storage/emulated/0',
    };
    for (final entry in aliases.entries) {
      if (normalized == entry.key || normalized.startsWith('${entry.key}/')) {
        return '${entry.value}${normalized.substring(entry.key.length)}';
      }
    }
    return normalized;
  }

  // ─────────────────────────────────────────────────────────
  // PRIVATE — Collecte des fichiers audio
  // ─────────────────────────────────────────────────────────

  Future<List<String>> _collectAudioFiles(
    String directoryPath, {
    Set<String>? seenPaths,
    Set<String>? seenAliasFingerprints,
  }) async {
    final directory = Directory(directoryPath);
    if (!directory.existsSync()) return [];

    final audioFiles = <String>[];
    final canonicalSeen = seenPaths ?? <String>{};
    final aliasSeen = seenAliasFingerprints ?? <String>{};
    try {
      await for (final entity in directory.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File || !AudioTrack.isSupportedFormat(entity.path)) {
          continue;
        }

        // Resolve each audio file exactly once, before it enters seenPaths.
        String canonicalPath;
        try {
          canonicalPath = _normalizePath(await entity.resolveSymbolicLinks());
          if (_normalizePath(entity.path) != canonicalPath) {
            _diagnosticResolvedPathDifferences++;
          }
          if (_pathResolutionSamplesLogged < 10) {
            Logger.debug(
              'Path sample ${_pathResolutionSamplesLogged + 1}: raw="${entity.path}" resolved="$canonicalPath"',
              'MusicScanner',
            );
            _pathResolutionSamplesLogged++;
          }
        } on FileSystemException catch (error) {
          canonicalPath = _normalizePath(entity.absolute.path);
          Logger.warning(
            'Path resolution unavailable; using absolute path "${entity.path}": $error',
            'MusicScanner',
          );
        }

        if (!canonicalSeen.add(canonicalPath)) continue;

        // Fallback for known storage-root aliases when symbolic resolution
        // does not collapse them. The tuple is deliberately case-sensitive.
        try {
          final stat = await entity.stat();
          final aliasPath = _knownStorageAliasPath(canonicalPath);
          final parent = p.dirname(aliasPath);
          final name = p.basename(aliasPath);
          final fingerprint = '$parent|$name|${stat.size}|'
              '${stat.modified.millisecondsSinceEpoch}';
          if (!aliasSeen.add(fingerprint)) {
            _diagnosticAliasesIgnored++;
            canonicalSeen.remove(canonicalPath);
            Logger.info(
              'Known storage alias skipped: "${entity.path}"',
              'MusicScanner',
            );
            continue;
          }
        } on FileSystemException {
          // If metadata cannot be read, do not apply the fallback heuristic.
        }

        audioFiles.add(canonicalPath);
        _diagnosticFilesFound++;
      }
    } catch (error) {
      Logger.warning('Directory scan incomplete for "$directoryPath": $error');
    }
    return audioFiles;
  }

  // ─────────────────────────────────────────────────────────
  // PRIVATE — Extraction des métadonnées
  // ─────────────────────────────────────────────────────────

  Future<List<AudioTrack>> _extractNormally(List<String> filePaths) async {
    final tracks = <AudioTrack>[];
    final total = filePaths.length;
    var processed = 0;

    for (final path in filePaths) {
      if (!_isScanning) break;
      try {
        final track = await _metadataService.extractMetadata(path);
        if (track != null) tracks.add(track);
      } catch (_) {}

      processed++;
      if (processed % 5 == 0 || processed == total) {
        final pct = (processed / total * 100).round();
        _emit(
          processed,
          total,
          tracks.length,
          '$pct % — $processed / $total fichiers traités',
        );
        if (processed % 25 == 0 || processed == total) {
          await NotificationService().showScanProgress(
            tracks.length,
            message:
                '$pct % — ${tracks.length} piste${tracks.length > 1 ? 's' : ''} trouvée${tracks.length > 1 ? 's' : ''}',
            percentage: pct,
          );
        }
      }
    }
    return tracks;
  }

  Future<List<AudioTrack>> _extractWithIsolate(List<String> filePaths) async {
    final results = <AudioTrack>[];
    const batchSize = 20;
    final total = filePaths.length;
    var processed = 0;

    for (var i = 0; i < filePaths.length; i += batchSize) {
      if (!_isScanning) break;
      final end = (i + batchSize).clamp(0, filePaths.length);
      final batch = filePaths.sublist(i, end);

      try {
        final batchTracks = await compute(_scanBatchWorker, batch);
        results.addAll(batchTracks);
      } catch (e) {
        Logger.error('compute batch error: $e');
      }

      processed += batch.length;
      final pct = (processed / total * 100).round();
      _emit(
        processed,
        total,
        results.length,
        '$pct % — $processed / $total fichiers traités',
      );

      if (processed % (batchSize * 4) == 0 || processed >= total) {
        await NotificationService().showScanProgress(
          results.length,
          message:
              '$pct % — ${results.length} piste${results.length > 1 ? 's' : ''} trouvée${results.length > 1 ? 's' : ''}',
          percentage: pct,
        );
      }
    }
    return results;
  }

  static List<AudioTrack> _scanBatchWorker(List<String> filePaths) {
    final service = MetadataService();
    final tracks = <AudioTrack>[];
    for (final path in filePaths) {
      try {
        final track = service.extractMetadataSync(path);
        if (track != null) tracks.add(track);
      } catch (_) {}
    }
    return tracks;
  }

  // ─────────────────────────────────────────────────────────
  // PRIVATE — Helper émission
  // ─────────────────────────────────────────────────────────

  void _emit(int processed, int total, int found, String message) {
    if (!_progressController.isClosed) {
      _progressController.add(ScanProgress(processed, total, found, message));
    }
  }

  // ─────────────────────────────────────────────────────────
  // PUBLIC — Contrôle
  // ─────────────────────────────────────────────────────────

  void cancelScan() {
    if (_isScanning) {
      _isScanning = false;
      _emit(0, 0, 0, 'Scan annulé');
    }
  }

  void dispose() {
    _progressController.close();
    _metadataService.dispose();
  }
}

// ============================================================
// SCAN PROGRESS — Modèle de progression
// ============================================================

class ScanProgress {
  final int processed;
  final int total;
  final int found;
  final String message;

  const ScanProgress(this.processed, this.total, this.found, this.message);

  /// Pourcentage (0 – 100). Retourne 0 si total inconnu (phase découverte).
  double get percentage => total > 0 ? (processed / total * 100) : 0;

  /// Entier arrondi du pourcentage (0 – 100).
  int get percentageInt => percentage.round();

  @override
  String toString() =>
      'ScanProgress($processed/$total, $found trouvés, "$message")';
}

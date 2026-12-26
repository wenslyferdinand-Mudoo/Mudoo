// cspell:disable
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../models/audio_track.dart';
import 'mediastore_scanner_service.dart';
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

class MusicScannerService {
  static final MusicScannerService _instance = MusicScannerService._internal();
  factory MusicScannerService() => _instance;
  MusicScannerService._internal();

  final _metadataService = MetadataService();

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

    try {
      // ── Phase 1 : MediaStore (index système Android) ──────
      // Titre, artiste, album et durée réelle en quelques secondes —
      // c'est la source principale, avant toute collecte filesystem.
      _emit(0, 0, 0, 'Lecture de l\'index système…');

      final mediaStoreTracks = await MediaStoreScannerService()
          .queryAudioTracks();

      final indexedPaths = <String>{};
      final tracks = <AudioTrack>[];
      if (mediaStoreTracks != null) {
        for (final t in mediaStoreTracks) {
          if (indexedPaths.add(canonicalScanPath(t.path))) {
            tracks.add(t);
          }
        }
      }
      if (tracks.isNotEmpty) {
        Logger.error(
          'MusicScannerService: MediaStore a retourné ${tracks.length} pistes',
        );
        _emit(
          tracks.length,
          tracks.length,
          tracks.length,
          '${tracks.length} pistes trouvées dans l\'index système',
        );
      }

      // ── Phase 2 : Collecte filesystem (couverture complète) ──
      _emit(0, 0, 0, 'Recherche des dossiers audio sur l\'appareil…');

      final allDirs = await _getAllAudioDirectories();
      _emit(
        0,
        0,
        0,
        'Collecte des fichiers (${allDirs.length} dossiers analysés)…',
      );

      final seenPaths = <String>{};
      final filePaths = <String>[];

      for (final dir in allDirs) {
        final files = await _collectAudioFiles(dir.path);
        for (final f in files) {
          if (seenPaths.add(canonicalScanPath(f))) filePaths.add(f);
        }
        if (files.isNotEmpty) {
          _emit(
            filePaths.length,
            0,
            tracks.length,
            'Collecte… ${filePaths.length} fichier${filePaths.length > 1 ? 's' : ''} trouvé${filePaths.length > 1 ? 's' : ''}',
          );
        }
      }

      if (filePaths.isEmpty && tracks.isEmpty) {
        _emit(0, 0, 0, 'Aucun fichier audio trouvé sur l\'appareil');
        return [];
      }

      // ── Phase 3 : Extraction des fichiers hors index ──────
      final missingPaths = filePaths
          .where((p) => !indexedPaths.contains(canonicalScanPath(p)))
          .toList();

      if (missingPaths.isNotEmpty) {
        _emit(
          0,
          missingPaths.length,
          tracks.length,
          'Extraction de ${missingPaths.length} fichier${missingPaths.length > 1 ? 's' : ''} non indexé${missingPaths.length > 1 ? 's' : ''}…',
        );
        await NotificationService().showScanProgress(
          0,
          message:
              '0 % — ${missingPaths.length} fichiers hors index à analyser',
          percentage: 0,
        );

        final List<AudioTrack> extra;
        if (useIsolate && missingPaths.length > 50) {
          extra = await _extractWithIsolate(missingPaths);
        } else {
          extra = await _extractNormally(missingPaths);
        }
        for (final t in extra) {
          if (indexedPaths.add(canonicalScanPath(t.path))) {
            tracks.add(t);
          }
        }
      } else if (tracks.isNotEmpty) {
        _emit(
          tracks.length,
          tracks.length,
          tracks.length,
          'Métadonnées récupérées depuis l\'index système',
        );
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
      '$e0/music',
      '/sdcard/Music',
      '$e0/Download',
      '$e0/Downloads',
      '/sdcard/Download',
    ]) {
      add(p);
    }

    // ── WhatsApp Audio ──────────────────────────────────────
    for (final p in [
      '$e0/WhatsApp/Media/WhatsApp Audio',
      '$e0/Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Audio',
      '/sdcard/WhatsApp/Media/WhatsApp Audio',
    ]) {
      add(p);
    }

    // ── WhatsApp Business Audio ─────────────────────────────
    for (final p in [
      '$e0/WhatsApp Business/Media/WhatsApp Business Audio',
      '$e0/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/WhatsApp Business Audio',
      '/sdcard/WhatsApp Business/Media/WhatsApp Business Audio',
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
  /// Les chemins sont résolus (liens symboliques /sdcard → /storage/emulated/0)
  /// puis dédupliqués pour éviter de scanner deux fois le même dossier.
  List<Directory> _existingDirs(List<String> paths) {
    final result = <Directory>[];
    final seenCanonical = <String>{};
    for (final p in paths) {
      try {
        final d = Directory(p);
        if (!d.existsSync()) continue;
        var canonical = d.resolveSymbolicLinksSync();
        if (canonical.endsWith('/')) {
          canonical = canonical.substring(0, canonical.length - 1);
        }
        // /storage/self/primary et /storage/emulated/0 désignent le même
        // stockage interne (bind mount) : sans cette normalisation,
        // /sdcard/Music et /storage/emulated/0/Music sont scannés en double.
        if (canonical == '/storage/self/primary') {
          canonical = '/storage/emulated/0';
        } else if (canonical.startsWith('/storage/self/primary/')) {
          canonical =
              '/storage/emulated/0/${canonical.substring('/storage/self/primary/'.length)}';
        }
        if (seenCanonical.add(canonical)) result.add(d);
      } catch (_) {}
    }
    return result;
  }

  /// Canonicalise un chemin pour la COMPARAISON uniquement
  /// (déduplication scan/MediaStore) : les alias Android
  /// (`/sdcard`, `/mnt/sdcard`, `/storage/self/primary`) désignent tous
  /// `/storage/emulated/0`, et la comparaison ignore la casse.
  ///
  /// ⚠️ Ne JAMAIS utiliser ce résultat comme chemin physique : le
  /// stockage partagé Android est sensible à la casse pour les noms
  /// de fichiers (prouvé sur SM-G965U — 16 pistes injouables). Pour le
  /// chemin à persister, utiliser [physicalScanPath].
  static String canonicalScanPath(String path) {
    return physicalScanPath(path).toLowerCase();
  }

  /// Normalise les alias Android SANS toucher à la casse :
  /// `/sdcard/x`, `/mnt/sdcard/x`, `/storage/self/primary/x` →
  /// `/storage/emulated/0/x` en conservant la casse d'origine.
  /// C'est la seule forme sûre à écrire dans `tracks.path`.
  static String physicalScanPath(String path) {
    final p = path.replaceAll('\\', '/');
    const aliases = ['/sdcard', '/mnt/sdcard', '/storage/self/primary'];
    for (final alias in aliases) {
      if (p == alias) return '/storage/emulated/0';
      if (p.startsWith('$alias/')) {
        return '/storage/emulated/0/${p.substring(alias.length + 1)}';
      }
    }
    return p;
  }

  // ─────────────────────────────────────────────────────────
  // PRIVATE — Collecte des fichiers audio
  // ─────────────────────────────────────────────────────────

  Future<List<String>> _collectAudioFiles(String directoryPath) async {
    final directory = Directory(directoryPath);
    if (!directory.existsSync()) return [];

    final audioFiles = <String>[];
    try {
      await for (final entity in directory.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File && AudioTrack.isSupportedFormat(entity.path)) {
          audioFiles.add(entity.path);
        }
      }
    } catch (_) {}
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

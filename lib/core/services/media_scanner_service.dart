// cspell:disable
import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:id3tag/id3tag.dart';
import 'package:path_provider/path_provider.dart';
import '../../models/track_entity.dart';
import '../database/database_service.dart';
import '../logger.dart';
import '../../features/fingerprint/services/audio_processor.dart';

const List<String> supportedAudioExtensions = [
  '.mp3', '.flac', '.m4a', '.aac', '.ogg', '.opus', '.wav', '.wma', '.amr', '.awb', '.oga', '.spx',
];

const List<String> defaultMusicDirectories = [
  'Music', 'Podcasts', 'Audiobooks', 'Download', 'Downloads',
];

class ScanProgress {
  final int totalFiles;
  final int processedFiles;
  final int newTracks;
  final int updatedTracks;
  final String? currentFile;
  final String status;
  final double progressPercentage;

  ScanProgress({
    required this.totalFiles,
    required this.processedFiles,
    required this.newTracks,
    required this.updatedTracks,
    this.currentFile,
    required this.status,
  }) : progressPercentage = totalFiles > 0 ? (processedFiles / totalFiles * 100) : 0.0;
}

class ScanResult {
  final int totalFilesFound;
  final int newTracksAdded;
  final int tracksUpdated;
  final int tracksRemoved;
  final int errors;
  final Duration duration;
  final List<String> errorMessages;

  ScanResult({
    required this.totalFilesFound,
    required this.newTracksAdded,
    required this.tracksUpdated,
    required this.tracksRemoved,
    required this.errors,
    required this.duration,
    this.errorMessages = const [],
  });
}

class MediaScannerService {
  static final MediaScannerService _instance = MediaScannerService._internal();
  factory MediaScannerService() => _instance;
  MediaScannerService._internal();

  final MudooDatabase _database = MudooDatabase();
  StreamController<ScanProgress>? _progressController;
  bool _isScanning = false;
  bool _shouldCancel = false;

  Stream<ScanProgress>? get progressStream => _progressController?.stream;
  bool get isScanning => _isScanning;

  Future<ScanResult> fullScan({
    List<String>? customPaths,
    bool incremental = false,
    void Function(ScanProgress)? onProgress,
  }) async {
    if (_isScanning) throw StateError('Scan already in progress');
    _isScanning = true;
    _shouldCancel = false;
    _progressController = StreamController<ScanProgress>.broadcast();
    if (onProgress != null) _progressController!.stream.listen(onProgress);

    final stopwatch = Stopwatch()..start();
    final errors = <String>[];
    int newTracks = 0;
    int updatedTracks = 0;
    int removedTracks = 0;

    try {
      _reportProgress(status: 'Discovering files...', processed: 0, total: 0);
      final musicFiles = await _discoverAudioFiles(customPaths);
      if (_shouldCancel) return _createCancelledResult(stopwatch);

      final existingTracks = await _getExistingTrackPaths();
      final Set<String> foundPaths = {};

      _reportProgress(status: 'Scanning ${musicFiles.length} files...', processed: 0, total: musicFiles.length);

      const batchSize = 50;
      for (int i = 0; i < musicFiles.length; i += batchSize) {
        if (_shouldCancel) break;
        final batch = musicFiles.skip(i).take(batchSize).toList();
        final batchResults = await _processBatch(batch, existingTracks, musicFiles.length, i);
        newTracks += batchResults['new']! as int;
        updatedTracks += batchResults['updated']! as int;
        foundPaths.addAll(List<String>.from(batchResults['paths'] as List));
        if (batchResults['errors'] != null) errors.addAll(List<String>.from(batchResults['errors'] as List));
      }

      if (!incremental && !_shouldCancel) {
        _reportProgress(status: 'Checking for removed tracks...', processed: musicFiles.length, total: musicFiles.length);
        removedTracks = await _removeDeletedTracks(foundPaths);
      }

      stopwatch.stop();
      return ScanResult(
        totalFilesFound: musicFiles.length,
        newTracksAdded: newTracks,
        tracksUpdated: updatedTracks,
        tracksRemoved: removedTracks,
        errors: errors.length,
        duration: stopwatch.elapsed,
        errorMessages: errors,
      );
    } catch (e, st) {
      stopwatch.stop();
      errors.add('Scan error: $e');
      Logger.error('Media scan error: $e\n$st', 'MediaScanner');
      return ScanResult(totalFilesFound: 0, newTracksAdded: 0, tracksUpdated: 0, tracksRemoved: 0, errors: errors.length, duration: stopwatch.elapsed, errorMessages: errors);
    } finally {
      _isScanning = false;
      await _progressController?.close();
      _progressController = null;
    }
  }

  void cancelScan() => _shouldCancel = true;
  Future<ScanResult> quickScan() => fullScan(incremental: true);
  Future<ScanResult> scanDirectory(String path) => fullScan(customPaths: [path]);

  Future<List<TrackEntity>> scanAllAudio() async {
    await fullScan();
    final tracks = await _database.getAllTracks();
    return tracks.map((m) => TrackEntity.fromMap(m)).toList();
  }

  Future<void> dispose() async => await _progressController?.close();

  Future<List<File>> _discoverAudioFiles(List<String>? customPaths) async {
    final files = <File>[];
    final Set<String> scannedDirs = {};
    final List<Directory> searchDirs = [];

    if (customPaths != null && customPaths.isNotEmpty) {
      for (final path in customPaths) {
        final dir = Directory(path);
        if (await dir.exists()) searchDirs.add(dir);
      }
    } else {
      final appDir = await getApplicationDocumentsDirectory();
      final externalDir = await getExternalStorageDirectory();
      for (final dirName in defaultMusicDirectories) {
        final internalPath = '${appDir.parent.parent.parent.parent.path}/$dirName';
        final internalDir = Directory(internalPath);
        if (await internalDir.exists()) searchDirs.add(internalDir);
        if (externalDir != null) {
          final externalPath = '${externalDir.parent.parent.parent.parent.path}/$dirName';
          final externalDir2 = Directory(externalPath);
          if (await externalDir2.exists() && !scannedDirs.contains(externalPath)) {
            searchDirs.add(externalDir2);
            scannedDirs.add(externalPath);
          }
        }
      }
    }
    for (final dir in searchDirs) {
      if (_shouldCancel) break;
      await _scanDirectoryRecursive(dir, files, scannedDirs);
    }
    return files;
  }

  Future<void> _scanDirectoryRecursive(Directory dir, List<File> files, Set<String> scannedDirs) async {
    if (scannedDirs.contains(dir.path)) return;
    scannedDirs.add(dir.path);
    try {
      await for (final entity in dir.list(recursive: false, followLinks: false)) {
        if (_shouldCancel) return;
        if (entity is File) {
          final ext = entity.path.toLowerCase();
          if (supportedAudioExtensions.any((e) => ext.endsWith(e))) files.add(entity);
        } else if (entity is Directory) {
          final name = entity.path.split(Platform.pathSeparator).last;
          if (!name.startsWith('.') && !name.startsWith('_') && name != 'Android' && name != 'System') {
            await _scanDirectoryRecursive(entity, files, scannedDirs);
          }
        }
      }
    } catch (e) {
      Logger.debug('Error scanning ${dir.path}: $e', 'MediaScanner');
    }
  }

  Future<Map<String, dynamic>> _processBatch(List<File> files, Map<String, String> existingTracks, int totalFiles, int processedCount) async {
    int newCount = 0;
    int updatedCount = 0;
    final paths = <String>[];
    final errors = <String>[];

    for (int i = 0; i < files.length; i++) {
      if (_shouldCancel) break;
      final file = files[i];
      final path = file.path;
      paths.add(path);
      try {
        final stat = await file.stat();
        final existingId = existingTracks[path];
        bool needsUpdate = existingId == null;
        if (!needsUpdate) {
          final existingTrack = await _database.getTrack(existingId!);
          if (existingTrack != null) {
            final lastModified = existingTrack['date_modified'] as int? ?? 0;
            needsUpdate = stat.modified.millisecondsSinceEpoch > lastModified;
          }
        }
        if (needsUpdate || existingId == null) {
          final trackData = await _extractMetadata(file, existingId);
          try {
            final fingerprint = await AudioProcessor.fingerprintFile(path);
            if (fingerprint != null) {
              trackData['fingerprint'] = fingerprint;
              trackData['is_identified'] = 1;
            }
          } catch (e) {
            Logger.debug('Fingerprinting failed for $path: $e');
          }
          if (existingId == null) {
            await _database.insertTrack(trackData);
            newCount++;
          } else {
            await _database.updateTrack(existingId, trackData);
            updatedCount++;
          }
        }
        final currentProcessed = processedCount + i + 1;
        _reportProgress(status: 'Processing: ${file.path.split(Platform.pathSeparator).last}', processed: currentProcessed, total: totalFiles, newTracks: newCount, updatedTracks: updatedCount, currentFile: path);
      } catch (e) {
        errors.add('Error processing $path: $e');
        Logger.debug('Error processing file $path: $e', 'MediaScanner');
      }
    }
    return {'new': newCount, 'updated': updatedCount, 'paths': paths, 'errors': errors};
  }

  Future<Map<String, dynamic>> _extractMetadata(File file, String? existingId) async {
    final path = file.path;
    final stat = await file.stat();
    final now = DateTime.now().millisecondsSinceEpoch;
    final fileHash = await _computeFileHash(file);
    int dateAdded;
    if (existingId != null) {
      final existingTrack = await _database.getTrack(existingId);
      dateAdded = existingTrack?['date_added'] as int? ?? now;
    } else {
      dateAdded = now;
    }
    Map<String, dynamic> metadata = {
      'id': existingId ?? '${now}_${fileHash.substring(0, 16)}',
      'path': path, 'file_size': stat.size, 'date_modified': stat.modified.millisecondsSinceEpoch, 'date_added': dateAdded, 'file_hash': fileHash, 'format': path.split('.').last.toLowerCase(),
    };
    try {
      final audioMetadata = await _parseAudioMetadata(file);
      metadata.addAll(audioMetadata);
    } catch (e) {
      final fileName = path.split(Platform.pathSeparator).last;
      final nameWithoutExt = fileName.substring(0, fileName.lastIndexOf('.'));
      metadata['title'] = nameWithoutExt; metadata['artist'] = 'Unknown Artist'; metadata['album'] = 'Unknown Album';
    }
    return metadata;
  }

  Future<Map<String, dynamic>> _parseAudioMetadata(File file) async {
    final result = <String, dynamic>{};
    final ext = file.path.toLowerCase();
    if (ext.endsWith('.mp3')) {
      try {
        final parser = ID3TagReader(file);
        final tag = await parser.readTag();
        result['title'] = tag.title?.trim(); result['artist'] = tag.artist?.trim(); result['album'] = tag.album?.trim(); result['album_artist'] = tag.artist?.trim(); result['track_number'] = _parseTrackNumber(tag.track?.toString());
      } catch (e) {
        Logger.debug('ID3 parse error: $e', 'MediaScanner');
      }
    }
    if (result['title'] == null) {
      final fileName = file.path.split(Platform.pathSeparator).last;
      final nameWithoutExt = fileName.substring(0, fileName.lastIndexOf('.'));
      if (nameWithoutExt.contains(' - ')) {
        final parts = nameWithoutExt.split(' - ');
        result['artist'] = parts[0].trim(); result['title'] = parts.sublist(1).join(' - ').trim();
      } else {
        result['title'] = nameWithoutExt;
      }
    }
    result['title'] ??= 'Unknown Title'; result['artist'] ??= 'Unknown Artist'; result['album'] ??= 'Unknown Album';
    return result;
  }

  int? _parseTrackNumber(String? track) {
    if (track == null) return null;
    final parts = track.split('/');
    final trackPart = parts.isNotEmpty ? parts[0].trim() : track;
    return int.tryParse(trackPart);
  }

  Future<String> _computeFileHash(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final digest = md5.convert(bytes);
      return digest.toString();
    } catch (e) {
      final stat = await file.stat();
      final data = utf8.encode('${file.path}:${stat.size}:${stat.modified}');
      return md5.convert(data).toString();
    }
  }

  Future<Map<String, String>> _getExistingTrackPaths() async {
    final tracks = await _database.getAllTracks();
    return {for (final t in tracks) t['path'] as String: t['id'] as String};
  }

  Future<int> _removeDeletedTracks(Set<String> foundPaths) async {
    int removed = 0;
    final existing = await _getExistingTrackPaths();
    for (final path in existing.keys) {
      if (!foundPaths.contains(path)) {
        final id = existing[path]!;
        await _database.deleteTrack(id);
        removed++;
      }
    }
    return removed;
  }

  void _reportProgress({required String status, required int processed, required int total, int newTracks = 0, int updatedTracks = 0, String? currentFile}) {
    if (_progressController?.isClosed ?? true) return;
    _progressController!.add(ScanProgress(totalFiles: total, processedFiles: processed, newTracks: newTracks, updatedTracks: updatedTracks, currentFile: currentFile, status: status));
  }

  ScanResult _createCancelledResult(Stopwatch stopwatch) {
    stopwatch.stop();
    return ScanResult(totalFilesFound: 0, newTracksAdded: 0, tracksUpdated: 0, tracksRemoved: 0, errors: 0, duration: stopwatch.elapsed, errorMessages: ['Scan cancelled by user']);
  }
}

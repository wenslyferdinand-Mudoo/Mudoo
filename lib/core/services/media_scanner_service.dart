// cspell:disable
import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:id3tag/id3tag.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../database/database_service.dart';
import 'scan_reconciliation_policy.dart';
import '../logger.dart';
import '../../features/fingerprint/services/audio_processor.dart';

/// =====================================================
/// MEDIA SCANNER SERVICE
/// Advanced offline media library scanner
/// Supports: MP3, FLAC, M4A, OGG, WAV, AAC, WMA, OPUS
/// =====================================================

/// Audio file extensions supported
const List<String> supportedAudioExtensions = [
  '.mp3',
  '.flac',
  '.m4a',
  '.aac',
  '.ogg',
  '.opus',
  '.wav',
  '.wma',
  '.amr',
  '.awb',
  '.oga',
  '.spx',
];

/// Default music directories to scan
const List<String> defaultMusicDirectories = [
  'Music',
  'Podcasts',
  'Audiobooks',
  'Download',
  'Downloads',
];

/// Scan progress event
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
  }) : progressPercentage = totalFiles > 0
           ? (processedFiles / totalFiles * 100)
           : 0.0;
}

/// Scan result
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

class _AudioDiscoveryResult {
  const _AudioDiscoveryResult({
    required this.files,
    required this.scannedRoots,
    required this.isComplete,
    required this.errors,
  });

  final List<File> files;
  final List<String> scannedRoots;
  final bool isComplete;
  final List<String> errors;
}

/// =====================================================
/// BACKGROUND MEDIA SCANNER SERVICE
/// =====================================================
class MediaScannerService {
  static final MediaScannerService _instance = MediaScannerService._internal();
  factory MediaScannerService() => _instance;
  MediaScannerService._internal();

  final MudooDatabase _database = MudooDatabase();

  StreamController<ScanProgress>? _progressController;
  bool _isScanning = false;
  bool _shouldCancel = false;

  /// Stream of scan progress updates
  Stream<ScanProgress>? get progressStream => _progressController?.stream;

  /// Is currently scanning
  bool get isScanning => _isScanning;

  /// =====================================================
  /// PUBLIC SCANNING METHODS
  /// =====================================================

  /// Perform full library scan
  Future<ScanResult> fullScan({
    List<String>? customPaths,
    bool incremental = false,
    bool reconcileMissingTracks = false,
    void Function(ScanProgress)? onProgress,
  }) async {
    if (_isScanning) {
      throw StateError('Scan already in progress');
    }

    _isScanning = true;
    _shouldCancel = false;
    _progressController = StreamController<ScanProgress>.broadcast();

    if (onProgress != null) {
      _progressController!.stream.listen(onProgress);
    }

    final stopwatch = Stopwatch()..start();
    final errors = <String>[];
    int newTracks = 0;
    int updatedTracks = 0;
    int removedTracks = 0;

    try {
      // Discover all audio files
      _reportProgress(status: 'Discovering files...', processed: 0, total: 0);
      final discovery = await _discoverAudioFiles(customPaths);
      final musicFiles = discovery.files;
      errors.addAll(discovery.errors);

      if (_shouldCancel) {
        return _createCancelledResult(stopwatch);
      }

      // Get existing tracks for comparison (pre-fetch essential metadata)
      final existingTracks = await _getExistingTrackMetadata();
      final Set<String> foundPaths = {};

      _reportProgress(
        status: 'Scanning ${musicFiles.length} files...',
        processed: 0,
        total: musicFiles.length,
      );

      // Process in batches for performance
      const batchSize = 50;
      for (int i = 0; i < musicFiles.length; i += batchSize) {
        if (_shouldCancel) break;

        final batch = musicFiles.skip(i).take(batchSize).toList();
        final batchResults = await _processBatch(
          batch,
          existingTracks,
          musicFiles.length,
          i,
        );

        newTracks += batchResults['new']! as int;
        updatedTracks += batchResults['updated']! as int;
        foundPaths.addAll(
          List<String>.from(batchResults['paths'] as List<dynamic>),
        );

        if (batchResults['errors'] != null) {
          errors.addAll(
            List<String>.from(batchResults['errors'] as List<dynamic>),
          );
        }
      }

      // Missing-track reconciliation is deliberately opt-in. It is only
      // safe after a complete, error-free scan of the complete default roots.
      // A scoped scan, cancellation, skipped subtree, or any file error must
      // never be interpreted as evidence that other tracks were deleted.
      final mayReconcile = ScanReconciliationPolicy.canReconcileMissingTracks(
        requested: reconcileMissingTracks,
        incremental: incremental,
        customPathsProvided: customPaths != null,
        discoveryComplete: discovery.isComplete,
        cancelled: _shouldCancel,
        hasErrors: errors.isNotEmpty,
      );

      if (mayReconcile) {
        _reportProgress(
          status: 'Checking for removed tracks...',
          processed: musicFiles.length,
          total: musicFiles.length,
        );
        removedTracks = await _removeDeletedTracks(
          foundPaths,
          discovery.scannedRoots,
        );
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
    } catch (e, stackTrace) {
      stopwatch.stop();
      errors.add('Scan error: $e');
      Logger.error('Media scan error: $e\n$stackTrace', 'MediaScanner');
      return ScanResult(
        totalFilesFound: 0,
        newTracksAdded: newTracks,
        tracksUpdated: updatedTracks,
        tracksRemoved: removedTracks,
        errors: errors.length,
        duration: stopwatch.elapsed,
        errorMessages: errors,
      );
    } finally {
      _isScanning = false;
      await _progressController?.close();
      _progressController = null;
    }
  }

  /// Cancel ongoing scan
  void cancelScan() {
    _shouldCancel = true;
  }

  /// Quick scan for new files only
  Future<ScanResult> quickScan() async {
    return fullScan(incremental: true);
  }

  /// Scan specific directory
  Future<ScanResult> scanDirectory(String path) async {
    // A directory scan is always scoped and must never delete tracks from
    // outside that directory (or infer deletion from an incomplete subtree).
    return fullScan(customPaths: [path], incremental: true);
  }

  /// =====================================================
  /// FILE DISCOVERY
  /// =====================================================

  Future<_AudioDiscoveryResult> _discoverAudioFiles(
    List<String>? customPaths,
  ) async {
    final files = <File>[];
    final scannedRoots = <String>[];
    final errors = <String>[];
    final Set<String> visitedDirectories = {};
    bool isComplete = true;

    final List<Directory> searchDirs = [];

    if (customPaths != null && customPaths.isNotEmpty) {
      for (final path in customPaths) {
        final dir = Directory(path);
        try {
          if (await dir.exists()) {
            searchDirs.add(dir);
          } else {
            isComplete = false;
            errors.add('Requested scan directory is unavailable: $path');
          }
        } catch (e) {
          isComplete = false;
          errors.add('Cannot inspect requested scan directory $path: $e');
        }
      }
    } else {
      final appDir = await getApplicationDocumentsDirectory();
      final externalDir = await getExternalStorageDirectory();

      for (final dirName in defaultMusicDirectories) {
        final internalPath =
            '${appDir.parent.parent.parent.parent.path}/$dirName';
        final internalDir = Directory(internalPath);
        if (await internalDir.exists()) {
          searchDirs.add(internalDir);
        } else {
          // A missing configured root means the scan cannot prove global
          // completeness (for example, a storage volume may be unavailable).
          isComplete = false;
        }

        if (externalDir != null) {
          final externalPath =
              '${externalDir.parent.parent.parent.parent.path}/$dirName';
          final externalRoot = Directory(externalPath);
          if (await externalRoot.exists()) {
            searchDirs.add(externalRoot);
          } else {
            isComplete = false;
          }
        } else {
          isComplete = false;
        }
      }
    }

    // De-duplicate roots before traversing them.
    final uniqueRoots = <String, Directory>{};
    for (final dir in searchDirs) {
      uniqueRoots[p.normalize(p.absolute(dir.path))] = dir;
    }

    if (uniqueRoots.isEmpty) {
      isComplete = false;
    }

    for (final entry in uniqueRoots.entries) {
      if (_shouldCancel) {
        isComplete = false;
        break;
      }
      scannedRoots.add(entry.key);
      final subtreeComplete = await _scanDirectoryRecursive(
        entry.value,
        files,
        visitedDirectories,
        errors,
      );
      if (!subtreeComplete) isComplete = false;
    }

    return _AudioDiscoveryResult(
      files: files,
      scannedRoots: scannedRoots,
      isComplete: isComplete,
      errors: errors,
    );
  }

  /// Returns false if any part of this subtree could not be enumerated.
  /// A partial listing is useful for discovery, but never safe for deletion.
  Future<bool> _scanDirectoryRecursive(
    Directory dir,
    List<File> files,
    Set<String> scannedDirs,
    List<String> errors,
  ) async {
    final normalizedPath = p.normalize(p.absolute(dir.path));
    if (scannedDirs.contains(normalizedPath)) return true;
    scannedDirs.add(normalizedPath);

    bool isComplete = true;
    try {
      await for (final entity in dir.list(
        recursive: false,
        followLinks: false,
      )) {
        if (_shouldCancel) return false;

        if (entity is File) {
          final ext = entity.path.toLowerCase();
          if (supportedAudioExtensions.any((e) => ext.endsWith(e))) {
            files.add(entity);
          }
        } else if (entity is Directory) {
          final name = entity.path.split(Platform.pathSeparator).last;
          if (!name.startsWith('.') &&
              !name.startsWith('_') &&
              name != 'Android' &&
              name != 'System') {
            final childComplete = await _scanDirectoryRecursive(
              entity,
              files,
              scannedDirs,
              errors,
            );
            if (!childComplete) isComplete = false;
          } else {
            // Excluded folders may contain previously indexed tracks.
            isComplete = false;
          }
        } else if (entity is Link) {
          // Links are intentionally not followed; their targets are unknown.
          isComplete = false;
        }
      }
    } catch (e) {
      isComplete = false;
      errors.add('Error scanning ${dir.path}: $e');
      Logger.debug('Error scanning ${dir.path}: $e', 'MediaScanner');
    }

    return isComplete;
  }

  /// =====================================================
  /// BATCH PROCESSING
  /// =====================================================

  Future<Map<String, dynamic>> _processBatch(
    List<File> files,
    Map<String, Map<String, dynamic>> existingTracks,
    int totalFiles,
    int processedCount,
  ) async {
    final db = await _database.database;
    final batch = db.batch();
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
        // Check if file needs processing
        final stat = await file.stat();
        final existing = existingTracks[path];
        final existingId = existing?['id'] as String?;

        bool needsUpdate = existingId == null;

        if (!needsUpdate && existing != null) {
          // Check if file was modified using pre-fetched metadata
          final lastModified = existing['date_modified'] as int? ?? 0;
          needsUpdate = stat.modified.millisecondsSinceEpoch > lastModified;
        }

        if (needsUpdate || existingId == null) {
          final dateAdded = existing?['date_added'] as int?;
          final trackData = await _extractMetadata(file, existingId, dateAdded: dateAdded);

          // Priority 1: Background-safe fingerprinting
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
            batch.insert('tracks', trackData);
            newCount++;
          } else {
            batch.update('tracks', trackData, where: 'id = ?', whereArgs: [existingId]);
            updatedCount++;
          }
        }

        // Report progress
        final currentProcessed = processedCount + i + 1;
        _reportProgress(
          status: 'Processing: ${file.path.split(Platform.pathSeparator).last}',
          processed: currentProcessed,
          total: totalFiles,
          newTracks: newCount,
          updatedTracks: updatedCount,
          currentFile: path,
        );
      } catch (e) {
        errors.add('Error processing $path: $e');
        Logger.debug('Error processing file $path: $e', 'MediaScanner');
      }
    }

    if (!_shouldCancel && (newCount > 0 || updatedCount > 0)) {
      await batch.commit(noResult: true);
    }

    return {
      'new': newCount,
      'updated': updatedCount,
      'paths': paths,
      'errors': errors,
    };
  }

  /// =====================================================
  /// METADATA EXTRACTION
  /// =====================================================

  Future<Map<String, dynamic>> _extractMetadata(
    File file,
    String? existingId, {
    int? dateAdded,
  }) async {
    final path = file.path;
    final stat = await file.stat();
    final now = DateTime.now().millisecondsSinceEpoch;

    // Generate file hash for duplicate detection
    final fileHash = await _computeFileHash(file);

    // Basic file info
    final effectiveDateAdded = dateAdded ?? now;

    Map<String, dynamic> metadata = {
      'id': existingId ?? '${now}_${fileHash.substring(0, 16)}',
      'path': path,
      'file_size': stat.size,
      'date_modified': stat.modified.millisecondsSinceEpoch,
      'date_added': effectiveDateAdded,
      'file_hash': fileHash,
      'format': path.split('.').last.toLowerCase(),
    };

    // Extract audio metadata
    try {
      final audioMetadata = await _parseAudioMetadata(file);
      metadata.addAll(audioMetadata);
    } catch (e) {
      // Use filename as fallback
      final fileName = path.split(Platform.pathSeparator).last;
      final nameWithoutExt = fileName.substring(0, fileName.lastIndexOf('.'));
      metadata['title'] = nameWithoutExt;
      metadata['artist'] = 'Unknown Artist';
      metadata['album'] = 'Unknown Album';
    }

    return metadata;
  }

  Future<Map<String, dynamic>> _parseAudioMetadata(File file) async {
    final result = <String, dynamic>{};
    final ext = file.path.toLowerCase();

    if (ext.endsWith('.mp3')) {
      // Use ID3 parser for MP3
      try {
        final parser = ID3TagReader(file);
        final tag = await parser.readTag();

        result['title'] = tag.title?.trim();
        result['artist'] = tag.artist?.trim();
        result['album'] = tag.album?.trim();
        result['album_artist'] = tag.artist?.trim();
        result['track_number'] = _parseTrackNumber(tag.track?.toString());
      } catch (e) {
        Logger.debug('ID3 parse error: $e', 'MediaScanner');
      }
    }

    // For other formats or fallback, use filename parsing
    if (result['title'] == null) {
      final fileName = file.path.split(Platform.pathSeparator).last;
      final nameWithoutExt = fileName.substring(0, fileName.lastIndexOf('.'));

      // Try to parse "Artist - Title" format
      if (nameWithoutExt.contains(' - ')) {
        final parts = nameWithoutExt.split(' - ');
        result['artist'] = parts[0].trim();
        result['title'] = parts.sublist(1).join(' - ').trim();
      } else {
        result['title'] = nameWithoutExt;
      }
    }

    // Set defaults
    result['title'] ??= 'Unknown Title';
    result['artist'] ??= 'Unknown Artist';
    result['album'] ??= 'Unknown Album';

    return result;
  }

  int? _parseTrackNumber(String? track) {
    if (track == null) return null;
    final parts = track.split('/');
    final trackPart = parts.isNotEmpty ? parts[0].trim() : track;
    return int.tryParse(trackPart);
  }

  /// =====================================================
  /// UTILITY METHODS
  /// =====================================================

  Future<String> _computeFileHash(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final digest = md5.convert(bytes);
      return digest.toString();
    } catch (e) {
      // Fallback to path + size hash
      final stat = await file.stat();
      final data = utf8.encode('${file.path}:${stat.size}:${stat.modified}');
      return md5.convert(data).toString();
    }
  }

  /// Pre-fetch essential metadata for all existing tracks to avoid redundant queries
  Future<Map<String, Map<String, dynamic>>> _getExistingTrackMetadata() async {
    final db = await _database.database;
    final List<Map<String, dynamic>> results = await db.query(
      'tracks',
      columns: ['id', 'path', 'date_modified', 'date_added'],
    );

    return {
      for (final r in results)
        r['path'] as String: {
          'id': r['id'] as String,
          'date_modified': r['date_modified'] as int? ?? 0,
          'date_added': r['date_added'] as int? ?? DateTime.now().millisecondsSinceEpoch,
        }
    };
  }

  Future<int> _removeDeletedTracks(
    Set<String> foundPaths,
    List<String> scannedRoots,
  ) async {
    int removed = 0;
    final existing = await _getExistingTrackMetadata();
    final normalizedFoundPaths = foundPaths
        .map((path) => p.normalize(p.absolute(path)))
        .toSet();

    for (final path in existing.keys) {
      // Never reconcile records owned by another directory or storage flow.
      if (!ScanReconciliationPolicy.isWithinScannedRoots(
        candidatePath: path,
        roots: scannedRoots,
      )) {
        continue;
      }

      if (!normalizedFoundPaths.contains(p.normalize(p.absolute(path)))) {
        final id = existing[path]!['id'] as String;
        await _database.deleteTrack(id);
        removed++;
      }
    }

    return removed;
  }

  void _reportProgress({
    required String status,
    required int processed,
    required int total,
    int newTracks = 0,
    int updatedTracks = 0,
    String? currentFile,
  }) {
    if (_progressController?.isClosed ?? true) return;

    _progressController!.add(
      ScanProgress(
        totalFiles: total,
        processedFiles: processed,
        newTracks: newTracks,
        updatedTracks: updatedTracks,
        currentFile: currentFile,
        status: status,
      ),
    );
  }

  ScanResult _createCancelledResult(Stopwatch stopwatch) {
    stopwatch.stop();
    return ScanResult(
      totalFilesFound: 0,
      newTracksAdded: 0,
      tracksUpdated: 0,
      tracksRemoved: 0,
      errors: 0,
      duration: stopwatch.elapsed,
      errorMessages: ['Scan cancelled by user'],
    );
  }

  /// =====================================================
  /// TRACK TYPE DETECTION
  /// =====================================================

  Future<void> detectTrackTypes() async {
    final tracks = await _database.getAllTracks();

    for (final track in tracks) {
      final path = track['path'] as String;
      final title = (track['title'] as String?)?.toLowerCase() ?? '';
      final album = (track['album'] as String?)?.toLowerCase() ?? '';

      bool isAudiobook = false;
      bool isPodcast = false;

      // Detect audiobooks
      if (path.contains('/Audiobooks/') ||
          path.contains('/audiobooks/') ||
          title.contains('audiobook') ||
          title.contains('chapter') ||
          album.contains('audiobook')) {
        isAudiobook = true;
      }

      // Detect podcasts
      if (path.contains('/Podcasts/') ||
          path.contains('/podcasts/') ||
          title.contains('episode') ||
          title.contains('podcast') ||
          album.contains('podcast')) {
        isPodcast = true;
      }

      if (isAudiobook || isPodcast) {
        await _database.updateTrack(track['id'] as String, {
          'is_audiobook': isAudiobook ? 1 : 0,
          'is_podcast': isPodcast ? 1 : 0,
        });
      }
    }
  }
}

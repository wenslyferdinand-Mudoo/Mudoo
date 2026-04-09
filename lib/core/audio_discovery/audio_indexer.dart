// cspell:disable
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import '../../models/audio_track.dart';
import '../../core/services/notification_service.dart';
import '../../core/audio_language/language_detector.dart';
import '../../core/audio_language/language_cache_service.dart';
import '../logger.dart';

/// ============================================================
/// AUDIO FILE INDEX — Indexed audio file with language
/// ============================================================
class AudioFileIndex {
  final String id;
  final String path;
  final String hash;
  final String? title;
  final String? artist;
  final String? album;
  final Duration? duration;
  final int? bitrate;
  final String? language;
  final double? languageConfidence;
  final String source;
  final DateTime lastModified;
  final DateTime indexedAt;
  final Map<String, dynamic> metadata;

  AudioFileIndex({
    required this.id,
    required this.path,
    required this.hash,
    this.title,
    this.artist,
    this.album,
    this.duration,
    this.bitrate,
    this.language,
    this.languageConfidence,
    required this.source,
    required this.lastModified,
    required this.indexedAt,
    this.metadata = const {},
  });

  factory AudioFileIndex.fromTrack(
    AudioTrack track, {
    String? language,
    double? confidence,
  }) {
    return AudioFileIndex(
      id: track.id,
      path: track.path,
      hash: _computeHash(track.path),
      title: track.displayTitle,
      artist: track.artist,
      album: track.album,
      duration: Duration(milliseconds: track.durationMs),
      bitrate: track.bitrate,
      language: language,
      languageConfidence: confidence,
      source: track.language ?? 'unknown',
      lastModified: DateTime.now(),
      indexedAt: DateTime.now(),
      metadata: {
        'genre': track.genre,
        'year': track.year,
        'trackNumber': track.trackNumber,
        'fileSize': track.fileSize,
      },
    );
  }

  static String _computeHash(String path) {
    final bytes = utf8.encode(path);
    return sha256.convert(bytes).toString().substring(0, 16);
  }
}

/// ============================================================
/// AUDIO INDEXER — Index audio files with language analysis
/// ============================================================
class AudioIndexer {
  static AudioIndexer? _instance;
  factory AudioIndexer() => _instance ??= AudioIndexer._();
  AudioIndexer._();

  final List<AudioFileIndex> _indexedFiles = [];
  final _languageQueue = <AudioFileIndex>[];
  final _progressController = StreamController<double>.broadcast();

  Stream<double> get progressStream => _progressController.stream;

  bool _isAnalyzing = false;
  DateTime? _lastScanTimestamp;

  Future<void> initialize() async {
    Logger.info('Initializing AudioIndexer', 'AudioIndexer');
    await _loadIndexedFiles();
  }

  /// ============================================================
  /// INDEX TRACKS
  /// ============================================================

  Future<List<AudioFileIndex>> indexTracks(
    List<AudioTrack> tracks, {
    bool quickMode = false,
  }) async {
    Logger.info('Indexing ${tracks.length} tracks', 'AudioIndexer');

    final indexed = <AudioFileIndex>[];
    final total = tracks.length;

    for (var i = 0; i < tracks.length; i++) {
      final track = tracks[i];

      // Check if already indexed
      final existingIndex = _findByPath(track.path);
      if (existingIndex != null) {
        // Check if file modified
        final file = File(track.path);
        if (await file.exists()) {
          final stat = await file.stat();
          if (stat.modified.isAfter(existingIndex.lastModified)) {
            // Re-index modified file
            final index = AudioFileIndex.fromTrack(track);
            _updateIndex(index);
            indexed.add(index);
          }
        }
      } else {
        // New file
        final index = AudioFileIndex.fromTrack(track);
        _indexedFiles.add(index);
        indexed.add(index);

        // Add to language analysis queue
        if (!quickMode) {
          _languageQueue.add(index);
        }
      }

      // Progress
      final progress = (i + 1) / total;
      _progressController.add(progress);

      // Notification every 100 files
      if (i % 100 == 0) {
        await NotificationService().showScanProgress(
          (progress * 100).round(),
          message: 'Indexing: $i / $total',
          percentage: (progress * 100).round(),
        );
      }
    }

    _lastScanTimestamp = DateTime.now();
    await _saveIndexedFiles();

    Logger.info('Indexed ${indexed.length} new/updated files', 'AudioIndexer');
    return indexed;
  }

  /// ============================================================
  /// LANGUAGE ANALYSIS
  /// ============================================================

  Future<void> analyzeLanguages() async {
    if (_isAnalyzing || _languageQueue.isEmpty) return;

    _isAnalyzing = true;
    Logger.info(
      'Starting language analysis for ${_languageQueue.length} files',
      'AudioIndexer',
    );

    // Process in batches of 3 for performance
    const batchSize = 3;
    final total = _languageQueue.length;
    var processed = 0;

    while (_languageQueue.isNotEmpty) {
      final batch = _languageQueue.take(batchSize).toList();

      await Future.wait(batch.map((file) => _analyzeLanguage(file)));

      _languageQueue.removeWhere((f) => batch.contains(f));
      processed += batch.length;

      final progress = processed / total;
      _progressController.add(progress);

      // Small delay to prevent CPU overload
      await Future.delayed(const Duration(milliseconds: 100));
    }

    _isAnalyzing = false;
    await _saveIndexedFiles();

    Logger.info('Language analysis complete', 'AudioIndexer');
  }

  Future<void> _analyzeLanguage(AudioFileIndex file) async {
    // Check cache first
    final cache = LanguageCacheService();
    await cache.initialize();
    final cached = await cache.getCachedResult(file.path);

    String detectedLanguage;
    double confidence;

    if (cached != null && !cached.isExpired) {
      // Use cached result
      detectedLanguage = cached.language;
      confidence = cached.confidence;
      Logger.info(
        'Using cached language for ${file.path}: $detectedLanguage',
        'AudioIndexer',
      );
    } else {
      // Run language detection
      final detector = LanguageDetector();
      await detector.initialize();

      final result = await detector.detectLanguage(file.path);
      detectedLanguage = result.detectedLanguage;
      confidence = result.confidence;

      // Cache the result
      await cache.cacheResult(file.path, result);

      Logger.info(
        'Detected language for ${file.path}: $detectedLanguage ($confidence)',
        'AudioIndexer',
      );
    }

    // Update index with detected language
    final updatedIndex = AudioFileIndex(
      id: file.id,
      path: file.path,
      hash: file.hash,
      title: file.title,
      artist: file.artist,
      album: file.album,
      duration: file.duration,
      bitrate: file.bitrate,
      language: detectedLanguage,
      languageConfidence: confidence,
      source: file.source,
      lastModified: file.lastModified,
      indexedAt: file.indexedAt,
      metadata: {
        ...file.metadata,
        'languageDetected': detectedLanguage != 'unknown',
      },
    );

    _updateIndex(updatedIndex);
  }

  /// ============================================================
  /// GETTERS
  /// ============================================================

  Future<List<AudioFileIndex>> getAllFiles() async {
    return List.unmodifiable(_indexedFiles);
  }

  Future<List<AudioFileIndex>> getFilesByLanguage(String language) async {
    return _indexedFiles.where((f) => f.language == language).toList();
  }

  Future<Map<String, int>> getLanguageDistribution() async {
    final distribution = <String, int>{};
    for (final file in _indexedFiles) {
      final lang = file.language ?? 'unknown';
      distribution[lang] = (distribution[lang] ?? 0) + 1;
    }
    return distribution;
  }

  Future<AudioFileIndex?> getFileByPath(String path) async {
    return _findByPath(path);
  }

  Future<DateTime?> getLastScanTimestamp() async {
    return _lastScanTimestamp;
  }

  /// ============================================================
  /// REMOVE FILES
  /// ============================================================

  Future<void> removeByPaths(List<String> paths) async {
    _indexedFiles.removeWhere((f) => paths.contains(f.path));
    await _saveIndexedFiles();
  }

  /// ============================================================
  /// PRIVATE HELPERS
  /// ============================================================

  AudioFileIndex? _findByPath(String path) {
    try {
      return _indexedFiles.firstWhere((f) => f.path == path);
    } catch (e) {
      return null;
    }
  }

  void _updateIndex(AudioFileIndex updated) {
    final index = _indexedFiles.indexWhere((f) => f.path == updated.path);
    if (index >= 0) {
      _indexedFiles[index] = updated;
    }
  }

  Future<void> _loadIndexedFiles() async {
    // Load from persistent storage (database or shared prefs)
    // For now, starts empty
    _indexedFiles.clear();
  }

  Future<void> _saveIndexedFiles() async {
    // Save to persistent storage
    // Implementation depends on database service
  }

  void dispose() {
    _progressController.close();
  }
}

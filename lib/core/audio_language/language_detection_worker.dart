// cspell:disable
import 'dart:async';
import 'dart:isolate';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:workmanager/workmanager.dart';
import 'language_detector.dart';
import 'language_cache_service.dart';
import 'language_repository.dart';
import '../../services/database_service.dart';
import '../../models/audio_track.dart';
import '../logger.dart';

/// ============================================================
/// LANGUAGE DETECTION WORKER — Background Batch Analysis
/// ============================================================
/// Runs language detection in background using:
/// - Workmanager for periodic tasks
/// - Isolate for heavy computation off main thread
///
/// Trigger conditions:
/// - App idle for 5+ minutes
/// - Device charging
/// - WiFi connected (for cloud fallback)
/// - Manual trigger from settings
/// ============================================================

class LanguageDetectionWorker {
  static LanguageDetectionWorker? _instance;
  factory LanguageDetectionWorker() =>
      _instance ??= LanguageDetectionWorker._();

  LanguageDetectionWorker._()
    : _detector = LanguageDetector(),
      _cache = LanguageCacheService(),
      _repository = LanguageRepository(),
      _db = DatabaseService(),
      _registerWorkmanager = true;

  /// Creates an isolated worker with injected local services for deterministic
  /// tests. The production factory continues to use the app singletons.
  @visibleForTesting
  LanguageDetectionWorker.forTesting({
    required LanguageRepository repository,
    required DatabaseService databaseService,
  }) : _detector = LanguageDetector(),
       _cache = LanguageCacheService(),
       _repository = repository,
       _db = databaseService,
       _registerWorkmanager = false;

  static const String taskName = 'language_detection_batch';
  static const String uniqueWorkName = 'mudoo_language_analysis';

  final LanguageDetector _detector;
  final LanguageCacheService _cache;
  final LanguageRepository _repository;
  final DatabaseService _db;
  final bool _registerWorkmanager;

  bool _isInitialized = false;
  bool _isRunning = false;
  int _processedCount = 0;
  int _failedCount = 0;

  /// Callback for progress updates (UI)
  void Function(int processed, int total, String currentFile)? onProgress;
  void Function(bool complete, int success, int failed)? onComplete;

  Future<void> initialize() async {
    if (_isInitialized) return;

    await _detector.initialize();
    await _cache.initialize();
    await _repository.initialize();
    await _db.initialize();

    // Native background registration is omitted from isolated unit tests.
    if (_registerWorkmanager) {
      await Workmanager().initialize(callbackDispatcher);
    }

    _isInitialized = true;
    Logger.info('LanguageDetectionWorker initialized', 'LanguageWorker');
  }

  /// Register periodic background task
  Future<void> schedulePeriodicAnalysis() async {
    if (!_isInitialized) await initialize();

    await Workmanager().registerPeriodicTask(
      uniqueWorkName,
      taskName,
      frequency: const Duration(hours: 24),
      constraints: Constraints(
        networkType: NetworkType.notRequired,
        requiresBatteryNotLow: true,
        requiresCharging: false,
        requiresDeviceIdle: true,
        requiresStorageNotLow: false,
      ),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );

    Logger.info('Scheduled periodic language analysis', 'LanguageWorker');
  }

  /// Cancel background tasks
  Future<void> cancelScheduledAnalysis() async {
    await Workmanager().cancelByUniqueName(uniqueWorkName);
    Logger.info('Cancelled periodic language analysis', 'LanguageWorker');
  }

  /// Run manual batch analysis (foreground/background)
  Future<void> runBatchAnalysis({
    int maxTracks = 50,
    bool useIsolate = true,
  }) async {
    if (!_isInitialized) await initialize();
    if (_isRunning) {
      Logger.warning('Batch analysis already running', 'LanguageWorker');
      return;
    }

    _isRunning = true;
    _processedCount = 0;
    _failedCount = 0;

    try {
      // Get tracks pending analysis
      final pendingTracks = await _db.getTracksPendingLanguageAnalysis(
        limit: maxTracks,
      );

      if (pendingTracks.isEmpty) {
        Logger.info('No tracks pending language analysis', 'LanguageWorker');
        _isRunning = false;
        onComplete?.call(true, 0, 0);
        return;
      }

      Logger.info(
        'Starting batch analysis for ${pendingTracks.length} tracks',
        'LanguageWorker',
      );

      if (useIsolate) {
        await _runInIsolate(pendingTracks);
      } else {
        await _runSequential(pendingTracks);
      }

      Logger.info(
        'Batch analysis complete: $_processedCount success, $_failedCount failed',
        'LanguageWorker',
      );
      onComplete?.call(true, _processedCount, _failedCount);
    } catch (e, st) {
      Logger.error('Batch analysis failed', 'LanguageWorker', e, st);
      onComplete?.call(false, _processedCount, _failedCount);
    } finally {
      _isRunning = false;
    }
  }

  /// Run analysis in isolate (off main thread)
  Future<void> _runInIsolate(List<AudioTrack> tracks) async {
    final receivePort = ReceivePort();
    final sendPort = receivePort.sendPort;

    await Isolate.spawn(
      _isolateEntryPoint,
      _IsolateData(sendPort, tracks.map((t) => t.path).toList()),
    );

    await for (final message in receivePort) {
      if (message is _ProgressMessage) {
        _processedCount = message.processed;
        _failedCount = message.failed;
        onProgress?.call(message.processed, tracks.length, message.currentFile);
      } else if (message == 'done') {
        receivePort.close();
        break;
      }
    }
  }

  /// Sequential processing (for smaller batches)
  Future<void> _runSequential(List<AudioTrack> tracks) async {
    for (var i = 0; i < tracks.length; i++) {
      final track = tracks[i];

      try {
        // Check cache first
        final cached = await _cache.getCachedResult(track.path);
        if (cached != null && !cached.isExpired) {
          await _db.updateTrackLanguage(
            track.id,
            cached.language,
            cached.confidence,
          );
          _processedCount++;
        } else {
          // Run detection
          final result = await _detector.detectLanguage(track.path);
          await _cache.cacheResult(track.path, result);
          await _db.updateTrackLanguage(
            track.id,
            result.detectedLanguage,
            result.confidence,
          );
          _processedCount++;
        }

        onProgress?.call(i + 1, tracks.length, track.path);

        // Small delay to prevent UI freezing
        await Future.delayed(const Duration(milliseconds: 10));
      } catch (e) {
        Logger.error('Failed to analyze ${track.path}', 'LanguageWorker', e);
        _failedCount++;
      }
    }
  }

  /// Check if analysis is running
  bool get isRunning => _isRunning;
  bool get isInitialized => _isInitialized;

  /// Get current progress
  (int processed, int failed) get progress => (_processedCount, _failedCount);
}

/// Entry point for isolate
Future<void> _isolateEntryPoint(_IsolateData data) async {
  final detector = LanguageDetector();
  final cache = LanguageCacheService();
  final db = DatabaseService();

  await detector.initialize();
  await cache.initialize();
  await db.initialize();

  var processed = 0;
  var failed = 0;

  for (final path in data.filePaths) {
    try {
      final result = await detector.detectLanguage(path);
      await cache.cacheResult(path, result);

      // Update database
      final trackId = path.hashCode.toString();
      await db.updateTrackLanguage(
        trackId,
        result.detectedLanguage,
        result.confidence,
      );

      processed++;
    } catch (e) {
      failed++;
    }

    // Report progress
    data.sendPort.send(_ProgressMessage(processed, failed, path));

    // Yield to prevent blocking
    await Future.delayed(Duration.zero);
  }

  data.sendPort.send('done');
}

/// Data passed to isolate
class _IsolateData {
  final SendPort sendPort;
  final List<String> filePaths;

  _IsolateData(this.sendPort, this.filePaths);
}

/// Progress message from isolate
class _ProgressMessage {
  final int processed;
  final int failed;
  final String currentFile;

  _ProgressMessage(this.processed, this.failed, this.currentFile);
}

/// Workmanager callback dispatcher
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    switch (task) {
      case LanguageDetectionWorker.taskName:
        final worker = LanguageDetectionWorker();
        await worker.runBatchAnalysis(maxTracks: 20, useIsolate: true);
        return Future.value(true);
      default:
        return Future.value(false);
    }
  });
}

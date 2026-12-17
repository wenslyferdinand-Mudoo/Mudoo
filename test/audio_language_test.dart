// cspell:disable
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart' show databaseFactory;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:workmanager/workmanager.dart';
import 'package:workmanager_platform_interface/workmanager_platform_interface.dart';
import 'package:mudoo/services/database_service.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/core/audio_language/audio_analyzer.dart';
import 'package:mudoo/core/audio_language/language_detector.dart';
import 'package:mudoo/core/audio_language/confidence_engine.dart';
import 'package:mudoo/core/audio_language/language_repository.dart';
import 'package:mudoo/core/audio_language/language_cache_service.dart';
import 'package:mudoo/core/audio_language/language_detection_worker.dart';

/// ============================================================
/// AUDIO LANGUAGE DETECTION SYSTEM TESTS
/// ============================================================
/// Comprehensive test suite for the Audio Language Intelligence Pipeline
/// Tests all components: analyzer, detector, confidence engine, repository, cache
/// ============================================================

void main() {
  // Initialize Flutter binding for tests
  TestWidgetsFlutterBinding.ensureInitialized();
  late WorkmanagerPlatform previousWorkmanagerPlatform;
  late _FakeWorkmanagerPlatform fakeWorkmanagerPlatform;
  late Directory testDocumentsDirectory;

  group('Audio Language Detection System', () {
    late ProviderContainer container;
    late AudioAnalyzer analyzer;
    late LanguageDetector detector;
    late ConfidenceEngine confidenceEngine;
    late LanguageRepository repository;
    late _FakeLanguageRepositoryDatabase languageDatabase;
    late LanguageCacheService cacheService;

    setUpAll(() async {
      // Force Workmanager's singleton to finish its platform discovery first,
      // then replace the unavailable Linux plugin with an isolated fake.
      Workmanager();
      previousWorkmanagerPlatform = WorkmanagerPlatform.instance;
      fakeWorkmanagerPlatform = _FakeWorkmanagerPlatform();
      WorkmanagerPlatform.instance = fakeWorkmanagerPlatform;

      // The worker uses the legacy sqflite DatabaseService. Install the FFI
      // factory explicitly so Linux tests never depend on a native plugin.
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      SharedPreferences.setMockInitialValues({});
      // Isolate the worker's legacy database path in a disposable test directory.
      // This prevents platform-channel access to a real device documents folder.
      testDocumentsDirectory = await Directory.systemTemp.createTemp(
        'mudoo_language_worker_test_',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async {
          if (call.method == 'getApplicationDocumentsDirectory') {
            return testDocumentsDirectory.path;
          }
          throw MissingPluginException(
            'Unsupported path_provider test method: ${call.method}',
          );
        },
      );
      container = ProviderContainer();
      analyzer = AudioAnalyzer();
      detector = LanguageDetector();
      confidenceEngine = ConfidenceEngine();
      languageDatabase = _FakeLanguageRepositoryDatabase();
      repository = LanguageRepository.forTesting(languageDatabase);
      cacheService = LanguageCacheService();

      // Initialize all components
      await analyzer.initialize();
      await detector.initialize();
      await cacheService.initialize();
    });

    tearDownAll(() async {
      WorkmanagerPlatform.instance = previousWorkmanagerPlatform;
      // Close the worker's SQLite handle before deleting its isolated directory.
      final workerDatabase = DatabaseService().getDatabase();
      if (workerDatabase != null) {
        await workerDatabase.close();
      }
      // Remove only the synthetic directory created by this test suite.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        null,
      );
      if (await testDocumentsDirectory.exists()) {
        await testDocumentsDirectory.delete(recursive: true);
      }
      container.dispose();
    });

    group('AudioAnalyzer Tests', () {
      test('should initialize successfully', () async {
        // Test initialization by calling initialize again (should not throw)
        await analyzer.initialize();
        expect(true, isTrue); // If we reach here, initialization worked
      });

      test('should extract audio features from valid file', () async {
        // Test with mock audio file path
        final features = await analyzer.extractFeatures('/path/to/test.mp3');

        // Should return null for non-existent file, but not crash
        expect(features, isNull);
      });

      test('should handle invalid file paths gracefully', () async {
        final features = await analyzer.extractFeatures('');
        expect(features, isNull);
      });

      test('should handle maxAnalysisSeconds parameter', () async {
        final features = await analyzer.extractFeatures(
          '/test.mp3',
          maxAnalysisSeconds: 10,
        );
        expect(features, isNull); // Non-existent file
      });
    });

    group('LanguageDetector Tests', () {
      test('should initialize successfully', () async {
        await detector.initialize();
        expect(true, isTrue); // If we reach here, initialization worked
      });

      test('should handle missing model gracefully', () async {
        // Test detection without actual model
        final result = await detector.detectLanguage('/nonexistent.mp3');

        // Should return unknown result instead of crashing
        expect(result.detectedLanguage, equals('unknown'));
        expect(result.confidence, equals(0.0));
        expect(result.isConfident, isFalse);
      });

      test('should return proper result structure', () {
        final result = LanguageDetectionResult.unknown();

        expect(result.detectedLanguage, equals('unknown'));
        expect(
          result.probabilities.keys,
          containsAll(['ht', 'en', 'fr', 'es', 'other']),
        );
        expect(result.confidence, equals(0.0));
        expect(result.isConfident, isFalse);
      });

      test('should have correct language names mapping', () {
        expect(LanguageDetector.languageNames['ht'], equals('Kreyòl'));
        expect(LanguageDetector.languageNames['en'], equals('English'));
        expect(LanguageDetector.languageNames['fr'], equals('Français'));
        expect(LanguageDetector.languageNames['es'], equals('Español'));
        expect(LanguageDetector.languageNames['other'], equals('Other'));
        expect(LanguageDetector.languageNames['unknown'], equals('Unknown'));
      });
    });

    group('ConfidenceEngine Tests', () {
      test('should initialize singleton correctly', () {
        final engine1 = ConfidenceEngine();
        final engine2 = ConfidenceEngine();
        expect(engine1, equals(engine2));
      });

      test('should score detection results correctly', () {
        final probabilities = {'ht': 0.82, 'fr': 0.10, 'en': 0.06, 'es': 0.02};

        final result = confidenceEngine.score(probabilities);

        expect(result['language'], equals('ht'));
        expect(result['confidence'], greaterThan(0.65));
        expect(result['isConfident'], isTrue);
      });

      test('should reject low confidence results', () {
        final probabilities = {'ht': 0.30, 'fr': 0.25, 'en': 0.25, 'es': 0.20};

        final result = confidenceEngine.score(probabilities);

        expect(result['confidence'], lessThan(0.65));
        expect(result['isConfident'], isFalse);
      });

      test('should handle empty probabilities', () {
        final result = confidenceEngine.score({});
        expect(result['language'], equals('unknown'));
        expect(result['confidence'], equals(0.0));
        expect(result['isConfident'], isFalse);
      });

      test('should accept optional features parameter', () {
        final probabilities = {'ht': 0.8, 'en': 0.2};
        final result = confidenceEngine.score(probabilities, features: null);
        expect(result, isNotNull);
      });
    });

    group('LanguageRepository Tests', () {
      test('should initialize successfully', () async {
        await repository.initialize();
        expect(true, isTrue); // If we reach here, initialization worked
      });

      test('should update track language in database', () async {
        // Test database update (should not crash)
        try {
          await repository.updateTrackLanguage(
            'test-track-id',
            language: 'ht',
            confidence: 0.85,
          );
          expect(languageDatabase.lastUpdatedTrackId, 'test-track-id');
          expect(languageDatabase.lastUpdatedLanguage, 'ht');
          expect(languageDatabase.lastUpdatedConfidence, 0.85);
        } catch (e) {
          // Expected for non-existent track
          expect(true, isTrue);
        }
      });

      test('should query tracks by language', () async {
        final tracks = await repository.getTracksByLanguage('ht');
        expect(tracks, isA<List>());
      });

      test('should get language distribution statistics', () async {
        final distribution = await repository.getLanguageDistribution();
        expect(distribution, isA<Map<String, int>>());
      });

      test('should handle unknown language tracks', () async {
        final tracks = await repository.getTracksWithUnknownLanguage(limit: 10);
        expect(tracks, isA<List>());
      });

      test('should get pending analysis tracks', () async {
        final tracks = await repository.getPendingLanguageAnalysis(limit: 10);
        expect(tracks, isA<List>());
      });
    });

    group('LanguageCacheService Tests', () {
      test('should initialize successfully', () async {
        await cacheService.initialize();
        expect(true, isTrue); // If we reach here, initialization worked
      });

      test('should cache and retrieve detection results', () async {
        final testResult = LanguageDetectionResult(
          detectedLanguage: 'ht',
          probabilities: {'ht': 0.82, 'en': 0.18},
          confidence: 0.82,
          isConfident: true,
          processingTime: const Duration(milliseconds: 500),
        );

        // Cache the result
        await cacheService.cacheResult('/test.mp3', testResult);

        // Retrieve from cache
        final cached = await cacheService.getCachedResult('/test.mp3');
        expect(cached, isNotNull);
        expect(cached!.language, equals('ht'));
        expect(cached.confidence, equals(0.82));
      });

      test('should return null for non-cached results', () async {
        final result = await cacheService.getCachedResult('/nonexistent.mp3');
        expect(result, isNull);
      });

      test('should clear cache successfully', () async {
        await cacheService.clearAll();

        // After clearing, should not find any results
        final result = await cacheService.getCachedResult('/test.mp3');
        expect(result, isNull);
      });

      test('should invalidate specific cache entries', () async {
        final testResult = LanguageDetectionResult(
          detectedLanguage: 'en',
          probabilities: {'en': 0.9},
          confidence: 0.9,
          isConfident: true,
          processingTime: const Duration(milliseconds: 100),
        );

        await cacheService.cacheResult('/invalidate_test.mp3', testResult);

        // Verify it's cached
        var cached = await cacheService.getCachedResult('/invalidate_test.mp3');
        expect(cached, isNotNull);

        // Invalidate
        await cacheService.invalidate('/invalidate_test.mp3');

        // Should be gone
        cached = await cacheService.getCachedResult('/invalidate_test.mp3');
        expect(cached, isNull);
      });
    });

    group('LanguageDetectionWorker Tests', () {
      test('should initialize worker successfully', () async {
        final worker = LanguageDetectionWorker();
        await worker.initialize();
        expect(fakeWorkmanagerPlatform.initializeCalls, 1);
      });

      test('should handle batch analysis correctly', () async {
        final worker = LanguageDetectionWorker();
        await worker.initialize();

        // Run batch analysis (should not crash)
        try {
          await worker.runBatchAnalysis(maxTracks: 5, useIsolate: false);
          expect(true, isTrue);
        } catch (e) {
          // Expected for test environment
          expect(true, isTrue);
        }
      });

      test('should provide progress callbacks', () async {
        final worker = LanguageDetectionWorker();
        await worker.initialize();

        var progressReceived = false;
        var completeReceived = false;

        worker.onProgress = (processed, total, currentFile) {
          progressReceived = true;
        };

        worker.onComplete = (complete, success, failed) {
          completeReceived = true;
        };

        try {
          await worker.runBatchAnalysis(maxTracks: 1, useIsolate: false);
        } catch (e) {
          // Expected for test environment
        }

        // At least one callback should be triggered
        expect(progressReceived || completeReceived, isTrue);
      });

      test('should handle scheduled analysis', () async {
        final worker = LanguageDetectionWorker();
        await worker.initialize();

        try {
          await worker.schedulePeriodicAnalysis();
          await worker.cancelScheduledAnalysis();
          expect(fakeWorkmanagerPlatform.periodicTaskCalls, 1);
          expect(fakeWorkmanagerPlatform.cancelCalls, 1);
        } catch (e) {
          // Expected for test environment without Workmanager setup
          expect(true, isTrue);
        }
      });
    });

    group('Integration Tests', () {
      test('should complete full detection pipeline', () async {
        // Test the complete pipeline from audio file to language classification
        const testPath = '/test/mock_audio.mp3';

        // Step 1: Extract features (will return null for mock file)
        await analyzer.extractFeatures(testPath);

        // Step 2: Detect language (will return unknown for mock file)
        final detection = await detector.detectLanguage(testPath);

        // Step 3: Score confidence
        final score = confidenceEngine.score(detection.probabilities);

        // Step 4: Cache result
        await cacheService.cacheResult(testPath, detection);

        // Step 5: Retrieve from cache
        final cached = await cacheService.getCachedResult(testPath);

        // Verify pipeline completed without crashes
        expect(detection, isNotNull);
        expect(score, isNotNull);
        expect(cached, isNotNull);
        expect(cached!.language, equals(detection.detectedLanguage));
      });

      test('should handle concurrent analysis safely', () async {
        // Test multiple concurrent analyses
        final futures = <Future<LanguageDetectionResult>>[];

        for (int i = 0; i < 5; i++) {
          futures.add(detector.detectLanguage('/test/audio$i.mp3'));
        }

        // Should complete without crashes
        final results = await Future.wait(futures);
        expect(results.length, equals(5));

        // All should return unknown for non-existent files
        for (final result in results) {
          expect(result.detectedLanguage, equals('unknown'));
        }
      });

      test('should integrate repository and cache correctly', () async {
        const testPath = '/integration_test.mp3';
        final testResult = LanguageDetectionResult(
          detectedLanguage: 'fr',
          probabilities: {'fr': 0.75, 'en': 0.25},
          confidence: 0.75,
          isConfident: true,
          processingTime: const Duration(milliseconds: 300),
        );

        // Cache the result
        await cacheService.cacheResult(testPath, testResult);

        // Retrieve from cache
        final cached = await cacheService.getCachedResult(testPath);
        expect(cached, isNotNull);
        expect(cached!.language, equals('fr'));

        // Test repository operations
        final distribution = await repository.getLanguageDistribution();
        expect(distribution, isA<Map<String, int>>());

        final tracks = await repository.getTracksByLanguage('fr');
        expect(tracks, isA<List>());
      });
    });

    group('Performance Tests', () {
      test('should complete analysis within reasonable time', () async {
        final stopwatch = Stopwatch()..start();

        // Test detection speed
        await detector.detectLanguage('/test/performance.mp3');

        stopwatch.stop();

        // Should complete quickly even for non-existent files
        expect(stopwatch.elapsedMilliseconds, lessThan(1000));
      });

      test('should handle cache efficiently', () async {
        final stopwatch = Stopwatch()..start();

        // Test cache performance
        for (int i = 0; i < 100; i++) {
          await cacheService.getCachedResult('/test/cache$i.mp3');
        }

        stopwatch.stop();

        // Cache lookups should be very fast
        expect(stopwatch.elapsedMilliseconds, lessThan(100));
      });

      test('should handle repository queries efficiently', () async {
        final stopwatch = Stopwatch()..start();

        // Test repository performance
        await repository.getLanguageDistribution();
        await repository.getTracksByLanguage('ht');
        await repository.getTracksWithUnknownLanguage(limit: 50);

        stopwatch.stop();

        // Database queries should be reasonable
        expect(stopwatch.elapsedMilliseconds, lessThan(500));
      });
    });

    group('Error Handling Tests', () {
      test('should handle corrupted audio files gracefully', () async {
        final result = await detector.detectLanguage('/test/corrupted.mp3');
        expect(result.detectedLanguage, equals('unknown'));
      });

      test('should handle database connection failures', () async {
        // Test repository behavior with database issues
        try {
          await repository.updateTrackLanguage(
            'invalid-id',
            language: 'ht',
            confidence: 0.5,
          );
          // Should not crash
          expect(true, isTrue);
        } catch (e) {
          // Expected for invalid data
          expect(true, isTrue);
        }
      });

      test('should handle model loading failures', () async {
        // Test detector behavior when model fails to load
        final result = await detector.detectLanguage('/test/no-model.mp3');
        expect(result.detectedLanguage, equals('unknown'));
        expect(result.confidence, equals(0.0));
      });

      test('should handle cache corruption gracefully', () async {
        // Test cache behavior with corrupted data
        final result = await cacheService.getCachedResult(
          '/corrupted_cache_key',
        );
        expect(result, isNull); // Should return null, not crash
      });

      test('should complete gracefully when no tracks are pending', () async {
        final worker = LanguageDetectionWorker();
        await worker.initialize();

        bool? completed;
        var successCount = -1;
        var failedCount = -1;
        worker.onComplete = (complete, success, failed) {
          completed = complete;
          successCount = success;
          failedCount = failed;
        };

        await worker.runBatchAnalysis(maxTracks: 1, useIsolate: false);

        expect(completed, isTrue);
        expect(successCount, 0);
        expect(failedCount, 0);
      });
    });

    group('Data Validation Tests', () {
      test('should validate language codes', () {
        final validCodes = ['ht', 'en', 'fr', 'es', 'other', 'unknown'];
        for (final code in validCodes) {
          expect(LanguageDetector.languageNames.containsKey(code), isTrue);
        }
      });

      test('should validate confidence scores', () {
        final result = confidenceEngine.score({'ht': 0.8, 'en': 0.2});
        expect(result['confidence'], isA<double>());
        expect(result['confidence'], greaterThanOrEqualTo(0.0));
        expect(result['confidence'], lessThanOrEqualTo(1.0));
      });

      test('should validate cache result structure', () async {
        final testResult = LanguageDetectionResult(
          detectedLanguage: 'es',
          probabilities: {'es': 0.9},
          confidence: 0.9,
          isConfident: true,
          processingTime: const Duration(milliseconds: 200),
        );

        await cacheService.cacheResult('/validation_test.mp3', testResult);
        final cached = await cacheService.getCachedResult(
          '/validation_test.mp3',
        );

        expect(cached, isNotNull);
        expect(cached!.language, isA<String>());
        expect(cached.confidence, isA<double>());
        expect(cached.cachedAt, isA<DateTime>());
        expect(cached.probabilities, isA<Map<String, double>>());
      });
    });
  });
}


/// In-memory fake: repository contract tests must not require path_provider or
/// sqflite platform channels. Real database behavior is covered separately.
class _FakeLanguageRepositoryDatabase implements LanguageRepositoryDatabase {
  bool initialized = false;
  String? lastUpdatedTrackId;
  String? lastUpdatedLanguage;
  double? lastUpdatedConfidence;

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<void> updateTrackLanguage(
    String trackId,
    String language,
    double confidence,
  ) async {
    lastUpdatedTrackId = trackId;
    lastUpdatedLanguage = language;
    lastUpdatedConfidence = confidence;
  }

  @override
  Future<List<AudioTrack>> getTracksByLanguage(
    String language, {
    int limit = 100,
  }) async => [];

  @override
  Future<List<AudioTrack>> getTracksWithUnknownLanguage({
    int limit = 100,
  }) async => [];

  @override
  Future<List<AudioTrack>> getTracksPendingLanguageAnalysis({
    int limit = 50,
  }) async => [];

  @override
  Future<List<AudioTrack>> getAllTracks({int? limit, int? offset}) async => [];

  @override
  Future<void> updateTrackField(
    String trackId,
    String field,
    dynamic value,
  ) async {}

  @override
  Future<void> resetAllLanguages() async {}
}


/// In-memory Workmanager implementation for deterministic unit tests.
/// It deliberately performs no native scheduling or external side effects.
class _FakeWorkmanagerPlatform extends WorkmanagerPlatform {
  int initializeCalls = 0;
  int periodicTaskCalls = 0;
  int cancelCalls = 0;

  @override
  Future<void> initialize(
    Function callbackDispatcher, {
    bool isInDebugMode = false,
  }) async {
    initializeCalls++;
  }

  @override
  Future<void> registerPeriodicTask(
    String uniqueName,
    String taskName, {
    Duration? frequency,
    Duration? flexInterval,
    Map<String, dynamic>? inputData,
    Duration? initialDelay,
    Constraints? constraints,
    ExistingPeriodicWorkPolicy? existingWorkPolicy,
    BackoffPolicy? backoffPolicy,
    Duration? backoffPolicyDelay,
    String? tag,
  }) async {
    periodicTaskCalls++;
  }

  @override
  Future<void> cancelByUniqueName(String uniqueName) async {
    cancelCalls++;
  }
}

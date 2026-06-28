// cspell:disable
import 'dart:async';
import 'dart:math';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:workmanager/workmanager.dart';
import '../core/logger.dart';
import '../models/audio_fingerprint.dart';
import 'music_recognition_api.dart';
import 'recognition_queue_service.dart';

/// ============================================================
/// RECOGNITION SYNC SERVICE - Retry & Background Sync
/// ============================================================
///
/// Responsibilities:
/// - Monitor network connectivity
/// - Process pending fingerprints when online
/// - Retry failed recognitions with exponential backoff
/// - Schedule background sync using WorkManager
/// - Update fingerprint status after recognition
///
/// Architecture:
/// - Offline-first: queues persist until processed
/// - Retry with exponential backoff (prevents API spam)
/// - Background sync via WorkManager for battery efficiency
/// - Respects API rate limits and quotas
///
class RecognitionSyncService {
  static final RecognitionSyncService _instance =
      RecognitionSyncService._internal();
  factory RecognitionSyncService() => _instance;
  RecognitionSyncService._internal();

  // ── Dependencies ─────────────────────────────────────────
  RecognitionQueueService? _queueService;
  MusicRecognitionApi? _recognitionApi;
  final _connectivity = Connectivity();

  // ── State ─────────────────────────────────────────────────
  bool _isInitialized = false;
  bool _isProcessing = false;
  Timer? _syncTimer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  // ── Configuration ──────────────────────────────────────────
  static const String _backgroundTaskName = 'recognition-sync';
  static const Duration _foregroundSyncInterval = Duration(minutes: 5);
  static const int _maxRetries = 5;
  static const Duration _baseRetryDelay = Duration(minutes: 10);

  // ── Stream Controllers ───────────────────────────────────
  final _syncStateController = StreamController<SyncState>.broadcast();
  final _recognitionCompleteController =
      StreamController<RecognitionCompleteEvent>.broadcast();

  // ── Public Streams ───────────────────────────────────────
  Stream<SyncState> get syncState => _syncStateController.stream;
  Stream<RecognitionCompleteEvent> get recognitionComplete =>
      _recognitionCompleteController.stream;

  // ── Lifecycle ────────────────────────────────────────────

  /// Initialize the sync service
  Future<void> initialize({MusicRecognitionApi? recognitionApi}) async {
    if (_isInitialized) return;

    try {
      _queueService = RecognitionQueueService();
      await _queueService!.initialize();

      _recognitionApi = recognitionApi ?? AcoustIdApi();

      // Setup connectivity monitoring
      _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
        _onConnectivityChangedList,
      );

      // Schedule periodic foreground sync
      _startForegroundSync();

      // Initialize WorkManager for background sync
      await _initializeBackgroundSync();

      _isInitialized = true;
      Logger.info('RecognitionSyncService initialized');

      // Check for pending items immediately
      await _checkAndProcessQueue();
    } catch (e, st) {
      Logger.error('Failed to initialize RecognitionSyncService', null, e, st);
    }
  }

  /// Dispose and cleanup
  Future<void> dispose() async {
    _syncTimer?.cancel();
    await _connectivitySubscription?.cancel();
    await _syncStateController.close();
    await _recognitionCompleteController.close();
    _isInitialized = false;
  }

  /// Set the recognition API implementation
  void setRecognitionApi(MusicRecognitionApi api) {
    _recognitionApi = api;
    Logger.info('Recognition API updated: ${api.apiName}');
  }

  // ── Sync Operations ──────────────────────────────────────

  /// Trigger immediate sync
  Future<void> syncNow() async {
    if (!_isInitialized) {
      Logger.warning('SyncService not initialized');
      return;
    }

    await _checkAndProcessQueue();
  }

  /// Cancel all pending recognitions
  Future<void> cancelAllPending() async {
    if (_queueService == null) return;

    final pending = await _queueService!.getPendingFingerprints();
    for (final fp in pending) {
      await _queueService!.updateFingerprintStatus(
        fp.id,
        status: FingerprintStatus.cancelled,
      );
    }

    Logger.info('Cancelled ${pending.length} pending recognitions');
  }

  /// Retry a specific failed fingerprint
  Future<bool> retryFingerprint(String fingerprintId) async {
    if (_queueService == null) return false;

    final fingerprint = await _queueService!.getFingerprint(fingerprintId);
    if (fingerprint == null) return false;

    if (fingerprint.status == FingerprintStatus.permanentFailure) {
      Logger.warning(
        'Cannot retry permanently failed fingerprint: $fingerprintId',
      );
      return false;
    }

    await _queueService!.updateFingerprintStatus(
      fingerprintId,
      status: FingerprintStatus.pending,
    );

    // Try to process immediately
    await _processFingerprint(fingerprint);
    return true;
  }

  /// Get sync statistics
  Future<SyncStats> getStats() async {
    if (_queueService == null) {
      return const SyncStats();
    }

    final queueStats = await _queueService!.getQueueStats();

    return SyncStats(
      pending: queueStats[FingerprintStatus.pending] ?? 0,
      processing: queueStats[FingerprintStatus.processing] ?? 0,
      identified: queueStats[FingerprintStatus.identified] ?? 0,
      failed: queueStats[FingerprintStatus.failed] ?? 0,
      permanentFailures: queueStats[FingerprintStatus.permanentFailure] ?? 0,
      cancelled: queueStats[FingerprintStatus.cancelled] ?? 0,
    );
  }

  // ── Private Implementation ────────────────────────────────

  void _onConnectivityChangedList(List<ConnectivityResult> results) {
    if (results.isEmpty || results.every((r) => r == ConnectivityResult.none)) {
      return;
    }

    Logger.info('Network connectivity restored: $results');

    // Process queue when connectivity restored
    _checkAndProcessQueue();
  }

  void _startForegroundSync() {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(_foregroundSyncInterval, (_) {
      _checkAndProcessQueue();
    });
  }

  Future<void> _initializeBackgroundSync() async {
    try {
      await Workmanager().initialize(_backgroundCallbackDispatcher);

      // Register periodic background task
      await Workmanager().registerPeriodicTask(
        _backgroundTaskName,
        _backgroundTaskName,
        frequency: const Duration(hours: 1),
        constraints: Constraints(
          networkType: NetworkType.connected,
          requiresBatteryNotLow: true,
        ),
      );

      Logger.info('Background sync scheduled');
    } catch (e, st) {
      Logger.error('Failed to initialize background sync', null, e, st);
    }
  }

  Future<void> _checkAndProcessQueue() async {
    if (_isProcessing) return;
    if (_queueService == null || _recognitionApi == null) return;

    // Check network availability
    final connectivityResult = await _connectivity.checkConnectivity();
    if (connectivityResult.isEmpty ||
        connectivityResult.every((r) => r == ConnectivityResult.none)) {
      Logger.info('No network connectivity, skipping sync');
      return;
    }

    // Check API availability
    if (!await _recognitionApi!.isAvailable()) {
      Logger.info('Recognition API not available');
      return;
    }

    _isProcessing = true;
    _syncStateController.add(SyncState.processing);

    try {
      // Get pending fingerprints (excluding those not ready for retry)
      final pending = await _getReadyFingerprints();

      if (pending.isEmpty) {
        Logger.info('No fingerprints ready for processing');
        _isProcessing = false;
        _syncStateController.add(SyncState.idle);
        return;
      }

      Logger.info('Processing ${pending.length} fingerprints');

      // Process each fingerprint
      for (final fingerprint in pending) {
        await _processFingerprint(fingerprint);

        // Small delay to prevent overwhelming the API
        await Future.delayed(const Duration(milliseconds: 500));
      }

      _syncStateController.add(SyncState.idle);
    } catch (e, st) {
      Logger.error('Error during sync', null, e, st);
      _syncStateController.add(SyncState.error);
    } finally {
      _isProcessing = false;
    }
  }

  Future<List<AudioFingerprint>> _getReadyFingerprints() async {
    if (_queueService == null) return [];

    final allPending = await _queueService!.getPendingFingerprints();
    final now = DateTime.now();

    return allPending.where((fp) {
      // Skip if max retries reached
      if (fp.attemptCount >= _maxRetries) {
        _markPermanentFailure(fp.id);
        return false;
      }

      // Check if enough time has passed since last attempt (exponential backoff)
      if (fp.lastAttemptAt != null) {
        final retryDelay = _calculateRetryDelay(fp.attemptCount);
        final nextAttemptTime = fp.lastAttemptAt!.add(retryDelay);

        if (now.isBefore(nextAttemptTime)) {
          return false; // Not ready for retry yet
        }
      }

      return true;
    }).toList();
  }

  Duration _calculateRetryDelay(int attemptCount) {
    // Exponential backoff: baseDelay * 2^attemptCount
    final multiplier = pow(2, attemptCount).toInt();
    return _baseRetryDelay * multiplier;
  }

  Future<void> _markPermanentFailure(String fingerprintId) async {
    if (_queueService == null) return;

    await _queueService!.updateFingerprintStatus(
      fingerprintId,
      status: FingerprintStatus.permanentFailure,
      error: 'Max retry attempts reached',
    );
  }

  Future<void> _processFingerprint(AudioFingerprint fingerprint) async {
    if (_queueService == null || _recognitionApi == null) return;

    try {
      // Mark as processing
      await _queueService!.updateFingerprintStatus(
        fingerprint.id,
        status: FingerprintStatus.processing,
      );

      // Submit to recognition API
      final result = await _recognitionApi!.recognize(fingerprint);

      if (result != null && result.confidence > 0.5) {
        // Success!
        await _queueService!.updateFingerprintStatus(
          fingerprint.id,
          status: FingerprintStatus.identified,
          result: result,
        );

        _recognitionCompleteController.add(
          RecognitionCompleteEvent(
            fingerprintId: fingerprint.id,
            success: true,
            result: result,
          ),
        );

        Logger.info(
          'Fingerprint identified: ${result.title} by ${result.artist}',
        );
      } else {
        // Not identified - mark as failed for retry
        await _queueService!.updateFingerprintStatus(
          fingerprint.id,
          status: FingerprintStatus.failed,
          error: 'No match found or confidence too low',
        );

        _recognitionCompleteController.add(
          RecognitionCompleteEvent(
            fingerprintId: fingerprint.id,
            success: false,
          ),
        );
      }
    } catch (e, st) {
      Logger.error(
        'Failed to process fingerprint ${fingerprint.id}',
        null,
        e,
        st,
      );

      await _queueService!.updateFingerprintStatus(
        fingerprint.id,
        status: FingerprintStatus.failed,
        error: e.toString(),
      );

      _recognitionCompleteController.add(
        RecognitionCompleteEvent(
          fingerprintId: fingerprint.id,
          success: false,
          error: e.toString(),
        ),
      );
    }
  }
}

/// Background task callback for WorkManager
@pragma('vm:entry-point')
void _backgroundCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    Logger.info('Background recognition sync task started');

    try {
      final syncService = RecognitionSyncService();
      await syncService.initialize();
      await syncService.syncNow();

      return Future.value(true);
    } catch (e, st) {
      Logger.error('Background sync task failed', null, e, st);
      return Future.value(false);
    }
  });
}

/// Sync state enum
enum SyncState { idle, processing, error }

/// Event fired when recognition completes
class RecognitionCompleteEvent {
  final String fingerprintId;
  final bool success;
  final RecognitionResult? result;
  final String? error;

  const RecognitionCompleteEvent({
    required this.fingerprintId,
    required this.success,
    this.result,
    this.error,
  });
}

/// Sync statistics
class SyncStats {
  final int pending;
  final int processing;
  final int identified;
  final int failed;
  final int permanentFailures;
  final int cancelled;

  const SyncStats({
    this.pending = 0,
    this.processing = 0,
    this.identified = 0,
    this.failed = 0,
    this.permanentFailures = 0,
    this.cancelled = 0,
  });

  int get total =>
      pending +
      processing +
      identified +
      failed +
      permanentFailures +
      cancelled;
  int get completed => identified + permanentFailures + cancelled;
}

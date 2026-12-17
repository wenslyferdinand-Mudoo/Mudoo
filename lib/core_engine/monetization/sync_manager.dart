import '../config/feature_flags.dart';
import '../resources/resource_manager.dart';
import 'analytics_offline_queue.dart';
import 'privacy_guard.dart';
import '../../utils/logger.dart';

/// Sync result after a deferred upload attempt.
class SyncResult {
  final int eventsSynced;
  final int eventsRemaining;
  final bool succeeded;
  final String? errorMessage;

  const SyncResult({
    required this.eventsSynced,
    required this.eventsRemaining,
    required this.succeeded,
    this.errorMessage,
  });
}

/// Sync Manager — deferred batch upload of analytics events.
///
/// Conditions for sync trigger:
///   network available + battery > 25% + device idle
///
/// DORMANT by default: guarded by [MudooVersionFlags.offlineAnalyticsQueue].
class SyncManager {
  final AnalyticsOfflineQueue _queue;
  final ResourceManager _resources;
  final PrivacyGuard _privacy;

  bool _syncing = false;

  SyncManager({
    required AnalyticsOfflineQueue queue,
    required ResourceManager resources,
    required PrivacyGuard privacy,
  }) : _queue = queue,
       _resources = resources,
       _privacy = privacy;

  bool get _active => MudooVersionFlags.offlineAnalyticsQueue;

  // ── Condition check ────────────────────────────────────────

  /// Returns true if sync conditions are currently met.
  bool canSync({required bool networkAvailable}) {
    if (!_active) return false;
    if (!networkAvailable) return false;
    if (_resources.isBatteryLow) return false;
    if (!_resources.isDeviceIdle) return false;
    if (_syncing) return false;
    return _queue.pendingCount > 0;
  }

  // ── Sync execution ─────────────────────────────────────────

  /// Attempt a deferred sync — no-op if conditions not met.
  Future<SyncResult> trySyncIfReady({required bool networkAvailable}) async {
    if (!canSync(networkAvailable: networkAvailable)) {
      Logger.debug(
        'SyncManager: sync skipped — '
        'network=$networkAvailable, '
        'battery=${(_resources.batteryLevel * 100).toStringAsFixed(0)}%, '
        'idle=${_resources.isDeviceIdle}, '
        'pending=${_queue.pendingCount}',
      );
      return SyncResult(
        eventsSynced: 0,
        eventsRemaining: _queue.pendingCount,
        succeeded: false,
        errorMessage: 'Sync conditions not met',
      );
    }

    return _runSync();
  }

  Future<SyncResult> _runSync() async {
    _syncing = true;
    Logger.info(
      'SyncManager: starting sync — ${_queue.pendingCount} event(s) pending',
    );

    try {
      final batch = _queue.nextBatch();
      if (batch.isEmpty) {
        _syncing = false;
        return const SyncResult(
          eventsSynced: 0,
          eventsRemaining: 0,
          succeeded: true,
        );
      }

      // Privacy check before transmission
      final safeBatch = batch
          .map((e) => _privacy.sanitize(e.toJson()))
          .toList();

      if (!_privacy.isSafeToTransmit(safeBatch.first)) {
        _syncing = false;
        return SyncResult(
          eventsSynced: 0,
          eventsRemaining: _queue.pendingCount,
          succeeded: false,
          errorMessage: 'Privacy guard blocked transmission',
        );
      }

      // [V3] Wire to actual HTTP endpoint when backend is ready
      // await _httpClient.post('/analytics/batch', body: safeBatch);
      Logger.info(
        'SyncManager: batch prepared — ${safeBatch.length} event(s) '
        '[backend endpoint not yet wired — V3 activation required]',
      );

      await _queue.clearSynced(batch);

      final result = SyncResult(
        eventsSynced: batch.length,
        eventsRemaining: _queue.pendingCount,
        succeeded: true,
      );

      Logger.info(
        'SyncManager: sync complete — '
        'synced=${result.eventsSynced}, '
        'remaining=${result.eventsRemaining}',
      );

      return result;
    } catch (e, st) {
      Logger.error('SyncManager: sync failed', error: e, stackTrace: st);
      return SyncResult(
        eventsSynced: 0,
        eventsRemaining: _queue.pendingCount,
        succeeded: false,
        errorMessage: e.toString(),
      );
    } finally {
      _syncing = false;
    }
  }
}

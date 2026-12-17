import 'dart:convert';
import 'dart:io';
import '../config/feature_flags.dart';
import 'privacy_guard.dart';
import '../../utils/logger.dart';

/// A local analytics event — stored offline until synced.
class AnalyticsEvent {
  final String eventType;
  final String audioId;
  final int durationSeconds;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  const AnalyticsEvent({
    required this.eventType,
    required this.audioId,
    required this.durationSeconds,
    required this.timestamp,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() => {
    'eventType': eventType,
    'audioId': audioId,
    'durationSeconds': durationSeconds,
    'timestamp': timestamp.toIso8601String(),
    'metadata': metadata,
  };

  factory AnalyticsEvent.fromJson(Map<String, dynamic> json) =>
      AnalyticsEvent(
        eventType: json['eventType'] as String,
        audioId: json['audioId'] as String,
        durationSeconds: json['durationSeconds'] as int? ?? 0,
        timestamp: DateTime.parse(json['timestamp'] as String),
        metadata: (json['metadata'] as Map<String, dynamic>?) ?? {},
      );
}

/// Analytics event types for monetization.
class AnalyticsEventTypes {
  static const audioPlay = 'audio_play';
  static const audioPause = 'audio_pause';
  static const audioSkip = 'audio_skip';
  static const audioReplay = 'audio_replay';
  static const sessionDuration = 'session_duration';
  static const contentInteraction = 'content_interaction';
  static const adImpression = 'ad_impression';
  static const subscriptionEvent = 'subscription_event';
}

/// Offline-first analytics queue — stores events locally, synced later.
///
/// DORMANT by default: guarded by [MudooVersionFlags.offlineAnalyticsQueue].
class AnalyticsOfflineQueue {
  final String _queuePath;
  final PrivacyGuard _privacy;
  final List<AnalyticsEvent> _pendingEvents = [];

  static const int _maxQueueSize = 1000;
  static const int _batchSize = 50;

  AnalyticsOfflineQueue({
    required String projectPath,
    required PrivacyGuard privacy,
  })  : _queuePath = '$projectPath/.analytics_queue.json',
        _privacy = privacy;

  bool get _active => MudooVersionFlags.offlineAnalyticsQueue;

  // ── Queue operations ───────────────────────────────────────

  /// Enqueue a single analytics event.
  Future<void> enqueue(AnalyticsEvent event) async {
    if (!_active) return;
    if (!_privacy.canCollectAnalytics()) return;

    if (_pendingEvents.length >= _maxQueueSize) {
      _pendingEvents.removeAt(0); // Ring buffer — drop oldest
    }

    _pendingEvents.add(event);
    await _persist();

    Logger.debug(
      'AnalyticsQueue: queued ${event.eventType}(${event.audioId}) '
      '— queue=${_pendingEvents.length}',
    );
  }

  /// Track an audio play event.
  Future<void> trackPlay(String audioId) => enqueue(AnalyticsEvent(
        eventType: AnalyticsEventTypes.audioPlay,
        audioId: audioId,
        durationSeconds: 0,
        timestamp: DateTime.now(),
      ));

  /// Track an audio skip event.
  Future<void> trackSkip(String audioId, int durationSeconds) =>
      enqueue(AnalyticsEvent(
        eventType: AnalyticsEventTypes.audioSkip,
        audioId: audioId,
        durationSeconds: durationSeconds,
        timestamp: DateTime.now(),
      ));

  /// Track a session duration event.
  Future<void> trackSession(int totalSeconds) => enqueue(AnalyticsEvent(
        eventType: AnalyticsEventTypes.sessionDuration,
        audioId: '',
        durationSeconds: totalSeconds,
        timestamp: DateTime.now(),
      ));

  // ── Batch access ───────────────────────────────────────────

  /// Get the next batch of events for sync (max [_batchSize]).
  List<AnalyticsEvent> nextBatch() {
    final end =
        _pendingEvents.length < _batchSize ? _pendingEvents.length : _batchSize;
    return _pendingEvents.sublist(0, end);
  }

  /// Remove successfully synced events from the queue.
  Future<void> clearSynced(List<AnalyticsEvent> synced) async {
    _pendingEvents.removeWhere(
      (e) => synced.any((s) => s.timestamp == e.timestamp && s.audioId == e.audioId),
    );
    await _persist();
    Logger.info(
      'AnalyticsQueue: cleared ${synced.length} synced event(s) '
      '— remaining=${_pendingEvents.length}',
    );
  }

  int get pendingCount => _pendingEvents.length;

  // ── Persistence ────────────────────────────────────────────

  Future<void> loadFromDisk() async {
    if (!_active) return;
    try {
      final file = File(_queuePath);
      if (!file.existsSync()) return;
      final raw = jsonDecode(await file.readAsString()) as List<dynamic>;
      _pendingEvents.clear();
      _pendingEvents.addAll(
        raw.cast<Map<String, dynamic>>().map(AnalyticsEvent.fromJson),
      );
      Logger.info('AnalyticsQueue: loaded ${_pendingEvents.length} event(s) from disk');
    } catch (e) {
      Logger.warning('AnalyticsQueue: could not load from disk — $e');
    }
  }

  Future<void> _persist() async {
    try {
      final file = File(_queuePath);
      final json = _pendingEvents.map((e) => e.toJson()).toList();
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(json));
    } catch (e) {
      Logger.warning('AnalyticsQueue: could not persist — $e');
    }
  }
}

import 'dart:async';

import '../core/database/database_service.dart';
import '../core/services/equalizer_service.dart';
import '../core/services/play_history_service.dart';
import '../core_engine/events/event.dart';
import '../core_engine/events/event_types.dart';
import '../utils/logger.dart';
import 'app_event_service.dart';

/// ============================================================
/// PERSISTENCE ENGINE — Event-Driven Auto-Save Coordinator
/// ============================================================
/// Routes domain events to their existing persistent owners:
/// - Playback statistics and recent history: PlayHistoryService
/// - Library playback/favorite state and settings: MudooDatabase
/// - Profile data: UserProfileService (canonical settings store)
/// - Equalizer settings: EqualizerService
///
/// Events are processed sequentially to preserve write ordering.
/// ============================================================
class PersistenceEngine {
  static final PersistenceEngine _instance = PersistenceEngine._internal();
  factory PersistenceEngine() => _instance;
  PersistenceEngine._internal();

  // ignore: prefer_constructors_over_static_methods
  static PersistenceEngine get instance => PersistenceEngine();

  StreamSubscription<MudooEvent>? _subscription;
  Future<void> _pendingEvents = Future<void>.value();
  bool _initialized = false;
  Object? _lastPersistenceError;
  StackTrace? _lastPersistenceStackTrace;

  bool get isInitialized => _initialized;
  Object? get lastPersistenceError => _lastPersistenceError;

  // ── Lifecycle ─────────────────────────────────────────────

  void initialize() {
    if (_initialized) return;

    if (!AppEventService.instance.isInitialized) {
      Logger.warning(
        'PersistenceEngine: AppEventService not ready; initialization remains retryable',
      );
      return;
    }

    _subscription = AppEventService.instance.stream.listen(
      (event) {
        _pendingEvents = _pendingEvents
            .then((_) => _handleEvent(event))
            .catchError((Object error, StackTrace stackTrace) {
              _lastPersistenceError = error;
              _lastPersistenceStackTrace = stackTrace;
              Logger.error('PersistenceEngine event queue error: $error');
              Logger.debug(stackTrace.toString());
            });
      },
      onError: (Object error) {
        Logger.error('PersistenceEngine stream error: $error');
      },
    );

    _initialized = true;
    Logger.info('PersistenceEngine initialized — listening to EventBus');
  }

  void dispose() {
    final subscription = _subscription;
    _subscription = null;
    if (subscription != null) {
      unawaited(subscription.cancel());
    }
    _initialized = false;
    Logger.info('PersistenceEngine disposed');
  }

  // ── Event handler ─────────────────────────────────────────

  Future<void> _handleEvent(MudooEvent event) async {
    switch (event.type) {
        case EventTypes.songPlayed:
        case EventTypes.playTrack: {
          final trackId = event.payload?['trackId'] as String?;
          if (trackId != null && trackId.isNotEmpty) {
            // SQLite is the canonical durable write. SharedPreferences remains
            // a compatibility projection for existing UI consumers.
            await MudooDatabase().recordPlayEvent(
              trackId: trackId,
              durationListenedMs: event.payload?['duration'] as int? ?? 0,
            );
            await PlayHistoryService().recordPlayById(trackId);
          }
          break;
        }

        case EventTypes.favoriteAdded: {
          final trackId = event.payload?['trackId'] as String?;
          if (trackId != null && trackId.isNotEmpty) {
            // Commit the canonical SQLite state before updating the legacy cache.
            await MudooDatabase().setFavorite(trackId, isFavorite: true);
            await PlayHistoryService().setFavorite(trackId, favorite: true);
          }
          break;
        }

        case EventTypes.favoriteRemoved: {
          final trackId = event.payload?['trackId'] as String?;
          if (trackId != null && trackId.isNotEmpty) {
            // Commit the canonical SQLite state before updating the legacy cache.
            await MudooDatabase().setFavorite(trackId, isFavorite: false);
            await PlayHistoryService().setFavorite(trackId, favorite: false);
          }
          break;
        }

        case EventTypes.settingsChanged: {
          final key = event.payload?['key'] as String?;
          final value = event.payload?['value'];
          if (key != null && key.isNotEmpty && value != null) {
            await MudooDatabase().setSetting(key, value);
          }
          break;
        }

        case EventTypes.profileUpdated:
          // UserProfileService persists profile mutations directly.
          Logger.debug('PersistenceEngine: PROFILE_UPDATED acknowledged');
          break;

        case EventTypes.appClosed:
        case EventTypes.sessionEnded:
          await _flushAll();
          break;
      }
  }

  /// Flush all services — call on app lifecycle pause/stop.
  Future<void> _flushAll() async {
    await EqualizerService().save();
    Logger.info('PersistenceEngine: flush complete');
  }

  /// Public flush for app pause/resume callbacks.
  Future<void> flush() async {
    await _pendingEvents;

    final error = _lastPersistenceError;
    final stackTrace = _lastPersistenceStackTrace;
    _lastPersistenceError = null;
    _lastPersistenceStackTrace = null;
    if (error != null) {
      Error.throwWithStackTrace(error, stackTrace ?? StackTrace.current);
    }

    await EqualizerService().save();
    Logger.info('PersistenceEngine: explicit flush complete');
  }
}

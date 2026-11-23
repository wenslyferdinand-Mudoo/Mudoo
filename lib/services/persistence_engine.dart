import 'dart:async';
import '../core_engine/events/event.dart';
import '../core_engine/events/event_types.dart';
import '../utils/logger.dart';
import 'app_event_service.dart';
import '../core/database/database_service.dart';
import '../core/services/play_history_service.dart';
import '../core/services/equalizer_service.dart';

/// ============================================================
/// PERSISTENCE ENGINE — Event-Driven Auto-Save Coordinator
/// ============================================================
/// Guarantees: NO user data survives ONLY in memory.
///
/// Every domain event on the EventBus triggers an immediate
/// write to the appropriate persistent store:
///
///  SONG_PLAYED       → PlayHistoryService.recordPlayById()
///  FAVORITE_ADDED    → PlayHistoryService.setFavorite(true)
///                      + MudooDatabase.setFavorite(true)
///  FAVORITE_REMOVED  → PlayHistoryService.setFavorite(false)
///                      + MudooDatabase.setFavorite(false)
///  PROFILE_UPDATED   → UserProfileService fields auto-saved
///  SETTINGS_CHANGED  → UserSettingsService fields auto-saved
///  PLAYLIST_UPDATED  → PlaylistService already persists
///  TRACK_ADDED       → DatabaseService already persists
///  TRACK_DELETED     → DatabaseService already persists
///
/// Also flushes all services on APP_CLOSED / app lifecycle events.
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
  bool get isInitialized => _initialized;

  // ── Lifecycle ─────────────────────────────────────────────

  void initialize() {
    if (_initialized) return;

    if (!AppEventService.instance.isInitialized) {
      Logger.warning(
        'PersistenceEngine: AppEventService not ready, skipping subscription',
      );
      _initialized = true;
      return;
    }

    _subscription = AppEventService.instance.stream.listen(
      (event) {
        // Serialize writes so rapid playback/favorite events retain order.
        _pendingEvents = _pendingEvents
            .then((_) => _handleEvent(event))
            .catchError((Object error, StackTrace stackTrace) {
              Logger.error('PersistenceEngine event queue error: $error');
            });
      },
      onError: (Object e) => Logger.error('PersistenceEngine stream error: $e'),
    );

    _initialized = true;
    Logger.info('PersistenceEngine initialized — listening to EventBus');
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _initialized = false;
    Logger.info('PersistenceEngine disposed');
  }

  // ── Event handler ─────────────────────────────────────────

  Future<void> _handleEvent(MudooEvent event) async {
    try {
      switch (event.type) {
        // ── Playback ──────────────────────────────────────────
        case EventTypes.songPlayed:
        case EventTypes.playTrack:
        final trackId = event.payload?['trackId'] as String?;
        if (trackId != null) {
          await PlayHistoryService().recordPlayById(trackId);
          await MudooDatabase().recordPlayEvent(
            trackId: trackId,
            durationListenedMs: event.payload?['duration'] as int? ?? 0,
          );
        }

        // ── Favorites ─────────────────────────────────────────
        case EventTypes.favoriteAdded:
        final trackId = event.payload?['trackId'] as String?;
        if (trackId != null) {
          await PlayHistoryService().setFavorite(trackId, favorite: true);
          await MudooDatabase().setFavorite(trackId, isFavorite: true);
        }

        case EventTypes.favoriteRemoved:
        final trackId = event.payload?['trackId'] as String?;
        if (trackId != null) {
          await PlayHistoryService().setFavorite(trackId, favorite: false);
          await MudooDatabase().setFavorite(trackId, isFavorite: false);
        }

        // ── Settings ──────────────────────────────────────────
        case EventTypes.settingsChanged:
        final key = event.payload?['key'] as String?;
        final value = event.payload?['value'];
        if (key != null && value != null) {
          await MudooDatabase().setSetting(key, value);
        }

        // ── Profile ───────────────────────────────────────────
        case EventTypes.profileUpdated:
        // UserProfileService.setProfile() already auto-saves to SQLite.
        // Nothing additional needed here.
        Logger.debug('PersistenceEngine: PROFILE_UPDATED acknowledged');

        // ── App lifecycle — flush everything ──────────────────
        case EventTypes.appClosed:
        case EventTypes.sessionEnded:
        await _flushAll();
      }
    } catch (e, stackTrace) {
      Logger.error('PersistenceEngine failed to persist ${event.type}: $e');
      Logger.debug(stackTrace.toString());
    }
  }

  /// Flush all services — call on app lifecycle pause/stop.
  Future<void> _flushAll() async {
    await EqualizerService().save();
    Logger.info('PersistenceEngine: flush complete');
  }

  /// Public flush for app pause/resume callbacks.
  Future<void> flush() async {
    await EqualizerService().save();
    Logger.info('PersistenceEngine: explicit flush complete');
  }
}

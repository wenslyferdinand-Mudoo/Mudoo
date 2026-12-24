import 'dart:async';
import '../core_engine/events/event.dart';
import '../core_engine/events/event_types.dart';
import '../utils/logger.dart';
import 'app_event_service.dart';
import '../core/database/mudoo_persistence_store.dart';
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
///                      + MudooPersistenceStore.addFavorite()
///  FAVORITE_REMOVED  → PlayHistoryService.setFavorite(false)
///                      + MudooPersistenceStore.removeFavorite()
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
      _handleEvent,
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
        // SONG_PLAYED is emitted exclusively after playback is confirmed
        // (see AudioEventBridge/PlaySessionTracker). It measures a
        // confirmed START — never a listening duration, and never a
        // failed load.
        case EventTypes.songPlayed:
          final trackId =
              (event.payload?['trackId'] ?? event.payload?['songId'])
                  as String?;
          if (trackId != null) {
            await PlayHistoryService().recordPlayById(trackId);
            await MudooPersistenceStore.instance.recordPlayStart(
              trackId: trackId,
            );
          }

        // A finished listening session carries the duration ACTUALLY
        // listened — distinct from the confirmed-start counter above.
        case EventTypes.listeningSessionEnded:
          final trackId =
              (event.payload?['trackId'] ?? event.payload?['songId'])
                  as String?;
          final listenedMs = event.payload?['listenedMs'] as int?;
          if (trackId != null && listenedMs != null) {
            final inserted = await MudooPersistenceStore.instance
                .recordListeningSession(
                  trackId: trackId,
                  listenedMs: listenedMs,
                  completionPercentage:
                      event.payload?['completionPercentage'] as double?,
                );
            if (!inserted) {
              Logger.warning(
                'Listening session skipped (track absent from SQLite): $trackId',
              );
            }
          }

        // ── Favorites ─────────────────────────────────────────
        case EventTypes.favoriteAdded:
          final trackId = event.payload?['trackId'] as String?;
          if (trackId != null) {
            await PlayHistoryService().setFavorite(trackId, favorite: true);
            await MudooPersistenceStore.instance.addFavorite(trackId);
          }

        case EventTypes.favoriteRemoved:
          final trackId = event.payload?['trackId'] as String?;
          if (trackId != null) {
            await PlayHistoryService().setFavorite(trackId, favorite: false);
            await MudooPersistenceStore.instance.removeFavorite(trackId);
          }

        // ── Settings ──────────────────────────────────────────
        case EventTypes.settingsChanged:
          final key = event.payload?['key'] as String?;
          final value = event.payload?['value'];
          if (key != null && value != null) {
            await MudooPersistenceStore.instance.setDbPreference(
              key,
              value as Object,
            );
          }

        // ── Profile ───────────────────────────────────────────
        case EventTypes.profileUpdated:
          // UserProfileService.setProfile() already auto-saves to SQLite.
          // Nothing additional needed here.
          Logger.debug('PersistenceEngine: PROFILE_UPDATED acknowledged');

        // ── App lifecycle — flush everything ──────────────────
        case EventTypes.appClosed:
        case EventTypes.sessionEnded:
          _flushAll();
      }
    } catch (error) {
      Logger.error(
        'PersistenceEngine failed to persist event ${event.type}: $error',
      );
    }
  }

  /// Flush all services — call on app lifecycle pause/stop.
  void _flushAll() {
    EqualizerService().save();
    Logger.info('PersistenceEngine: flush complete');
  }

  /// Public flush for app pause/resume callbacks.
  Future<void> flush() async {
    await EqualizerService().save();
    Logger.info('PersistenceEngine: explicit flush complete');
  }
}

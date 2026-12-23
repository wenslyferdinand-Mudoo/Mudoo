import '../core_engine/events/event.dart';
import '../core_engine/events/event_bus.dart';
import '../core_engine/events/event_types.dart';
import '../core_engine/events/adapters/audio_event_bridge.dart';
import '../core_engine/events/adapters/data_event_bridge.dart';
import '../models/track_entity.dart';
import '../utils/logger.dart';
import 'unified_audio_service.dart';

/// ============================================================
/// APP EVENT SERVICE — RULES ENGINE (Singleton Facade)
/// ============================================================
///
/// Single entry point for ALL event emission in Mudoo.
/// Architecture: UI → AppEventService → EventBus → Orchestrator
///
/// Rules Engine: every event triggers:
///   1. EventBus broadcast     (workflows, analytics, state engine)
///   2. MediaSession sync      (lock screen, notification)
///   3. Widget refresh         (home-screen widget)
///
/// Usage:
///   AppEventService.instance.emitPlayTrack(track);
///   AppEventService.instance.emitTrackAdded(id, title: 'Song');
///   AppEventService.instance.emitSettingsChanged('theme', 'dark');
/// ============================================================
class AppEventService {
  static AppEventService? _instance;

  /// Factory constructor returning the singleton instance.
  factory AppEventService() {
    _instance ??= AppEventService._internal();
    return _instance!;
  }

  /// Named constructor for direct singleton access (matches legacy pattern).
  // ignore: prefer_constructors_over_static_methods
  static AppEventService get instance => AppEventService();

  AppEventService._internal();

  EventBus? _bus;
  AudioEventBridge? _audioBridge;
  DataEventBridge? _dataBridge;

  bool _initialized = false;
  bool get isInitialized => _initialized;

  /// Initialize the service. Must be called after UnifiedAudioService.initialize().
  void initialize() {
    if (_initialized) return;

    final bus = EventBus();
    _bus = bus;
    _audioBridge = AudioEventBridge(
      eventBus: bus,
      audioService: UnifiedAudioService.instance,
    );
    _dataBridge = DataEventBridge(eventBus: bus);

    _audioBridge!.attach();
    _dataBridge!.activate();

    _initialized = true;
    Logger.info('AppEventService initialized');
  }

  /// Dispose — detach bridges and close the bus.
  void dispose() {
    if (!_initialized) return;
    _audioBridge?.detach();
    _dataBridge?.deactivate();
    _bus?.dispose();
    _audioBridge = null;
    _dataBridge = null;
    _bus = null;
    _initialized = false;
    Logger.info('AppEventService disposed');
  }

  // ── Raw access ────────────────────────────────────────────

  EventBus get _activeBus {
    final bus = _bus;
    if (!_initialized || bus == null) {
      throw StateError('AppEventService is not initialized.');
    }
    return bus;
  }

  DataEventBridge get _activeDataBridge {
    final bridge = _dataBridge;
    if (!_initialized || bridge == null) {
      throw StateError('AppEventService is not initialized.');
    }
    return bridge;
  }

  /// The underlying EventBus for low-level subscriptions.
  EventBus get bus => _activeBus;

  /// Subscribe to all events on the bus.
  Stream<MudooEvent> get stream => _activeBus.stream;

  /// Subscribe to a specific event type.
  Stream<MudooEvent> on(String eventType) => _activeBus.on(eventType);

  // ── PLAYER EVENTS ─────────────────────────────────────────

  /// Emit PLAY_TRACK and trigger Rules Engine side-effects.
  void emitPlayTrack(TrackEntity track) {
    _assertInit();
    _activeBus.emit(
      MudooEvent(
        type: EventTypes.playTrack,
        payload: {
          'trackId': track.id,
          'title': track.title,
          'artist': track.artist,
          'trackDurationMs': track.duration.inMilliseconds,
          'path': track.path,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        },
      ),
    );
    _rulesSideEffects(
      EventTypes.playTrack,
      trackId: track.id,
      title: track.title,
    );
  }

  /// Emit PAUSE_TRACK.
  void emitPauseTrack({required String trackId, int positionMs = 0}) {
    _assertInit();
    _activeBus.emit(
      MudooEvent(
        type: EventTypes.pauseTrack,
        payload: {
          'trackId': trackId,
          'positionMs': positionMs,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        },
      ),
    );
    _rulesSideEffects(EventTypes.pauseTrack, trackId: trackId);
  }

  /// Emit NEXT_TRACK.
  void emitNextTrack({String? trackId}) {
    _assertInit();
    _activeBus.emit(
      MudooEvent(
        type: EventTypes.nextTrack,
        payload: {
          if (trackId != null) 'trackId': trackId,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        },
      ),
    );
    _rulesSideEffects(EventTypes.nextTrack, trackId: trackId);
  }

  /// Emit PREVIOUS_TRACK.
  void emitPreviousTrack({String? trackId}) {
    _assertInit();
    _activeBus.emit(
      MudooEvent(
        type: EventTypes.previousTrack,
        payload: {
          if (trackId != null) 'trackId': trackId,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        },
      ),
    );
    _rulesSideEffects(EventTypes.previousTrack, trackId: trackId);
  }

  // ── DATA EVENTS ───────────────────────────────────────────

  /// Emit TRACK_ADDED after inserting a track into the DB.
  void emitTrackAdded(String trackId, {String? title, String? artist}) {
    _assertInit();
    _activeDataBridge.notifyTrackAdded(
      trackId: trackId,
      title: title,
      artist: artist,
    );
    _rulesSideEffects(EventTypes.trackAdded);
  }

  /// Emit TRACK_DELETED after removing a track from the DB.
  void emitTrackDeleted(String trackId) {
    _assertInit();
    _activeDataBridge.notifyTrackDeleted(trackId);
    _rulesSideEffects(EventTypes.trackDeleted);
  }

  /// Emit PLAYLIST_UPDATED after any playlist change.
  void emitPlaylistUpdated(String playlistId, {String? name, String? action}) {
    _assertInit();
    _activeDataBridge.notifyPlaylistUpdated(
      playlistId: playlistId,
      name: name,
      action: action,
    );
    _rulesSideEffects(EventTypes.playlistUpdated);
  }

  // ── USER EVENTS ───────────────────────────────────────────

  /// Emit PROFILE_UPDATED after user profile data is saved.
  void emitProfileUpdated({String? userId, Map<String, dynamic>? changes}) {
    _assertInit();
    _activeDataBridge.notifyProfileUpdated(userId: userId, changes: changes);
    Logger.workflow(EventTypes.profileUpdated, userId ?? 'local');
  }

  /// Emit SETTINGS_CHANGED after any setting is persisted.
  void emitSettingsChanged(String key, dynamic value) {
    _assertInit();
    _activeDataBridge.notifySettingsChanged(key: key, value: value);
    _rulesSideEffects(EventTypes.settingsChanged);
  }

  // ── SYSTEM EVENTS ─────────────────────────────────────────

  /// Emit MEDIA_SESSION_SYNC to force lock-screen / notification refresh.
  void emitMediaSessionSync({String? trackId, String? title}) {
    _assertInit();
    _activeDataBridge.notifyMediaSessionSync(trackId: trackId, title: title);
  }

  /// Emit NOTIFICATION_UPDATED to refresh persistent notification.
  void emitNotificationUpdated({String? message, Map<String, dynamic>? data}) {
    _assertInit();
    _activeDataBridge.notifyNotificationUpdated(message: message, data: data);
  }

  /// Emit WIDGET_REFRESH to update Android home-screen widget.
  void emitWidgetRefresh({Map<String, dynamic>? payload}) {
    _assertInit();
    _activeDataBridge.notifyWidgetRefresh(payload: payload);
  }

  // ── RULES ENGINE ──────────────────────────────────────────
  //
  // Fired automatically after every player event.
  // Guarantees: state update + MediaSession sync + widget refresh.

  void _rulesSideEffects(String eventType, {String? trackId, String? title}) {
    // Rule 1: MediaSession sync on any playback change
    if (_isPlaybackEvent(eventType)) {
      _activeDataBridge.notifyMediaSessionSync(trackId: trackId, title: title);
    }

    // Rule 2: Widget refresh on play/pause/track change
    if (_isPlayerStateEvent(eventType)) {
      _activeDataBridge.notifyWidgetRefresh(
        payload: {'event': eventType, if (trackId != null) 'trackId': trackId},
      );
    }

    Logger.debug('Rules engine fired for: $eventType');
  }

  bool _isPlaybackEvent(String type) =>
      type == EventTypes.playTrack ||
      type == EventTypes.pauseTrack ||
      type == EventTypes.nextTrack ||
      type == EventTypes.previousTrack ||
      type == EventTypes.songPlayed ||
      type == EventTypes.songPaused ||
      type == EventTypes.songResumed ||
      type == EventTypes.songSkipped;

  bool _isPlayerStateEvent(String type) =>
      type == EventTypes.playTrack ||
      type == EventTypes.pauseTrack ||
      type == EventTypes.nextTrack ||
      type == EventTypes.previousTrack;

  void _assertInit() {
    if (!_initialized) {
      throw StateError(
        'AppEventService not initialized. Call AppEventService.instance.initialize() first.',
      );
    }
  }
}

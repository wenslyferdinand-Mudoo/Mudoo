import '../event.dart';
import '../event_bus.dart';
import '../event_types.dart';
import '../../../utils/logger.dart';

/// Bridges data-layer mutations (tracks, playlists, profile, settings) into the
/// EventBus so the Orchestrator and State Engine stay aware of persistence changes.
///
/// Usage: call the matching notify* method immediately after every DB write.
class DataEventBridge {
  final EventBus eventBus;
  bool _active = false;

  DataEventBridge({required this.eventBus});

  void activate() {
    _active = true;
    Logger.info('DataEventBridge activated');
  }

  void deactivate() {
    _active = false;
    Logger.info('DataEventBridge deactivated');
  }

  bool get isActive => _active;

  // ── Track events ──────────────────────────────────────────

  /// Emit TRACK_ADDED after a track is inserted into the DB.
  void notifyTrackAdded({
    required String trackId,
    String? title,
    String? artist,
  }) {
    if (!_active) return;
    eventBus.emit(MudooEvent(
      type: EventTypes.trackAdded,
      payload: {
        'trackId': trackId,
        if (title != null) 'title': title,
        if (artist != null) 'artist': artist,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    ));
    Logger.workflow(EventTypes.trackAdded, title ?? trackId);
  }

  /// Emit TRACK_DELETED after a track is removed from the DB.
  void notifyTrackDeleted(String trackId) {
    if (!_active) return;
    eventBus.emit(MudooEvent(
      type: EventTypes.trackDeleted,
      payload: {
        'trackId': trackId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    ));
    Logger.workflow(EventTypes.trackDeleted, trackId);
  }

  // ── Playlist events ───────────────────────────────────────

  /// Emit PLAYLIST_UPDATED after any playlist modification (create/rename/reorder/delete).
  void notifyPlaylistUpdated({
    required String playlistId,
    String? name,
    String? action,
  }) {
    if (!_active) return;
    eventBus.emit(MudooEvent(
      type: EventTypes.playlistUpdated,
      payload: {
        'playlistId': playlistId,
        if (name != null) 'name': name,
        if (action != null) 'action': action,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    ));
    Logger.workflow(EventTypes.playlistUpdated, name ?? playlistId);
  }

  // ── User profile events ───────────────────────────────────

  /// Emit PROFILE_UPDATED after user profile data changes.
  void notifyProfileUpdated({String? userId, Map<String, dynamic>? changes}) {
    if (!_active) return;
    eventBus.emit(MudooEvent(
      type: EventTypes.profileUpdated,
      payload: {
        if (userId != null) 'userId': userId,
        if (changes != null) 'changes': changes,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    ));
    Logger.workflow(EventTypes.profileUpdated, userId ?? 'unknown');
  }

  // ── Settings events ───────────────────────────────────────

  /// Emit SETTINGS_CHANGED after any app setting is persisted.
  void notifySettingsChanged({required String key, dynamic value}) {
    if (!_active) return;
    eventBus.emit(MudooEvent(
      type: EventTypes.settingsChanged,
      payload: {
        'key': key,
        'value': value,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    ));
    Logger.workflow(EventTypes.settingsChanged, '$key=$value');
  }

  // ── System events ─────────────────────────────────────────

  /// Emit MEDIA_SESSION_SYNC to request a MediaSession metadata refresh.
  void notifyMediaSessionSync({String? trackId, String? title}) {
    if (!_active) return;
    eventBus.emit(MudooEvent(
      type: EventTypes.mediaSessionSync,
      payload: {
        if (trackId != null) 'trackId': trackId,
        if (title != null) 'title': title,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    ));
  }

  /// Emit NOTIFICATION_UPDATED when a persistent notification must refresh.
  void notifyNotificationUpdated({String? message, Map<String, dynamic>? data}) {
    if (!_active) return;
    eventBus.emit(MudooEvent(
      type: EventTypes.notificationUpdated,
      payload: {
        if (message != null) 'message': message,
        if (data != null) ...data,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    ));
  }

  /// Emit WIDGET_REFRESH to trigger Android home-screen widget update.
  void notifyWidgetRefresh({Map<String, dynamic>? payload}) {
    if (!_active) return;
    eventBus.emit(MudooEvent(
      type: EventTypes.widgetRefresh,
      payload: {
        ...?payload,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    ));
    Logger.workflow(EventTypes.widgetRefresh, 'refresh triggered');
  }
}

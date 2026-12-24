import '../event.dart';
import '../event_bus.dart';
import '../event_types.dart';
import '../../../services/play_session_tracker.dart';
import '../../../services/unified_audio_service.dart';
import '../../../utils/logger.dart';

/// Bridges UnifiedAudioService playback state into the EventBus.
/// Without this, the Orchestrator is blind to all playback events.
///
/// Confirmation semantics (P0):
///  - `SONG_PLAYED` is emitted ONLY after playback is actually
///    confirmed (`playing == true`) — never on track assignment.
///    A failed load therefore never produces a false listen.
///  - `LISTENING_SESSION_ENDED` carries the duration actually
///    listened, measured from position deltas by the
///    [PlaySessionTracker] — never the file's total duration.
///
/// Usage: call [attach] once at app startup after both services are initialized.
/// Call [detach] on app disposal.
class AudioEventBridge {
  final EventBus eventBus;
  final UnifiedAudioService audioService;
  bool _attached = false;

  late final PlaySessionTracker _tracker = PlaySessionTracker(
    onPlayConfirmed: _emitPlayConfirmed,
    onSessionFinalized: _emitSessionFinalized,
  );

  AudioEventBridge({required this.eventBus, required this.audioService});

  /// Attach listeners to UnifiedAudioService value notifiers.
  void attach() {
    if (_attached) return;
    _attached = true;

    audioService.currentTrack.addListener(_onTrackChanged);
    audioService.isPlaying.addListener(_onPlayStateChanged);
    audioService.position.addListener(_onPositionChanged);
    audioService.playbackReady.addListener(_onPlaybackReadyChanged);

    Logger.info('AudioEventBridge attached');
  }

  /// Detach all listeners.
  void detach() {
    if (!_attached) return;
    _attached = false;

    audioService.currentTrack.removeListener(_onTrackChanged);
    audioService.isPlaying.removeListener(_onPlayStateChanged);
    audioService.position.removeListener(_onPositionChanged);
    audioService.playbackReady.removeListener(_onPlaybackReadyChanged);
    _tracker.endSession();

    Logger.info('AudioEventBridge detached');
  }

  void _onTrackChanged() {
    final track = audioService.currentTrack.value;
    if (track == null) return;

    // Duration metadata may still be zero at this point; fall back to
    // the track's own duration, then to the player-reported duration.
    final durationMs = track.duration.inMilliseconds > 0
        ? track.duration.inMilliseconds
        : audioService.duration.value.inMilliseconds;

    _tracker.onTrackActivated(track.id, trackDurationMs: durationMs);
  }

  void _emitPlayConfirmed(String trackId) {
    final track = audioService.currentTrack.value;
    if (track == null || track.id != trackId) return;

    eventBus.emit(
      MudooEvent(
        type: EventTypes.songPlayed,
        payload: {
          'songId': track.id,
          'trackId': track.id,
          'songTitle': track.title,
          'artist': track.artist,
          'duration': audioService.duration.value.inSeconds,
          'durationMs': audioService.duration.value.inMilliseconds,
          'path': track.path,
        },
      ),
    );

    Logger.workflow(EventTypes.songPlayed, 'Confirmed: ${track.title}');
  }

  void _emitSessionFinalized(PlaySessionFinalized session) {
    eventBus.emit(
      MudooEvent(
        type: EventTypes.listeningSessionEnded,
        payload: {
          'trackId': session.trackId,
          'songId': session.trackId,
          'listenedMs': session.listenedMs,
          'completionPercentage': session.completionPercentage,
          'trackDurationMs': session.trackDurationMs,
        },
      ),
    );

    Logger.debug(
      'Listening session ended: ${session.trackId} '
      '(${session.listenedMs}ms, ${session.completionPercentage.toStringAsFixed(1)}%)',
    );
  }

  void _onPositionChanged() {
    _tracker.onPosition(audioService.position.value);
  }

  void _onPlaybackReadyChanged() {
    _tracker.onPlaybackReadyChanged(audioService.playbackReady.value);
  }

  void _onPlayStateChanged() {
    final isPlaying = audioService.isPlaying.value;
    final track = audioService.currentTrack.value;

    _tracker.onPlayingChanged(isPlaying);

    if (!isPlaying && track != null) {
      eventBus.emit(
        MudooEvent(
          type: EventTypes.songPaused,
          payload: {
            'songId': track.id,
            'position': audioService.position.value.inMilliseconds,
          },
        ),
      );
    } else if (isPlaying && track != null) {
      eventBus.emit(
        MudooEvent(
          type: EventTypes.songResumed,
          payload: {
            'songId': track.id,
            'position': audioService.position.value.inMilliseconds,
          },
        ),
      );
    }
  }

  bool get isAttached => _attached;
}

import '../event.dart';
import '../event_bus.dart';
import '../event_types.dart';
import '../../../services/unified_audio_service.dart';
import '../playback_session_accumulator.dart';
import '../../../utils/logger.dart';

/// Bridges UnifiedAudioService playback state into the EventBus.
/// Without this, the Orchestrator is blind to all playback events.
///
/// Usage: call [attach] once at app startup after both services are initialized.
/// Call [detach] on app disposal.
class AudioEventBridge {
  final EventBus eventBus;
  final UnifiedAudioService audioService;
  bool _attached = false;
  PlaybackSessionAccumulator? _session;

  AudioEventBridge({required this.eventBus, required this.audioService});

  /// Attach listeners to UnifiedAudioService value notifiers.
  void attach() {
    if (_attached) return;
    _attached = true;

    audioService.currentTrack.addListener(_onTrackChanged);
    audioService.isPlaying.addListener(_onPlayStateChanged);
    audioService.position.addListener(_onPositionChanged);

    Logger.info('AudioEventBridge attached');
  }

  /// Detach all listeners.
  void detach() {
    if (!_attached) return;
    _finalizeSession(reason: 'bridge_detached');
    _attached = false;

    audioService.currentTrack.removeListener(_onTrackChanged);
    audioService.isPlaying.removeListener(_onPlayStateChanged);
    audioService.position.removeListener(_onPositionChanged);

    Logger.info('AudioEventBridge detached');
  }

  void _onTrackChanged() {
    // Track selection is not proof that playback started. Finalize the prior
    // measured session; the next advancing position starts the new session.
    _finalizeSession(reason: 'track_changed');
  }

  void _onPositionChanged() {
    final positionMs = audioService.position.value.inMilliseconds;
    if (positionMs < 0) return;

    final session = _session;
    if (session == null) {
      final track = audioService.currentTrack.value;
      if (!audioService.isPlaying.value || track == null || positionMs <= 0) {
        return;
      }

      final reportedDurationMs = audioService.duration.value.inMilliseconds;
      final trackDurationMs = reportedDurationMs > 0
          ? reportedDurationMs
          : track.duration.inMilliseconds;
      final startedAtMs = DateTime.now().millisecondsSinceEpoch;
      final nextSession = PlaybackSessionAccumulator(
        trackId: track.id,
        trackDurationMs: trackDurationMs,
        playedAtMs: startedAtMs,
        initialPositionMs: positionMs,
      );
      _session = nextSession;

      eventBus.emit(
        MudooEvent(
          type: EventTypes.songPlayed,
          payload: {
            'trackId': track.id,
            'title': track.title,
            'artist': track.artist,
            'trackDurationMs': trackDurationMs,
            'playedAtMs': startedAtMs,
            'path': track.path,
          },
        ),
      );
      Logger.workflow(EventTypes.songPlayed, 'Track started: ${track.title}');
      return;
    }

    final previousPositionMs = session.lastPositionMs;
    session.updatePosition(
      positionMs,
      isPlaying: audioService.isPlaying.value,
    );

    // UnifiedAudioService.stop() resets the position after stopping.
    if (!audioService.isPlaying.value &&
        positionMs == 0 &&
        previousPositionMs > 0) {
      _finalizeSession(reason: 'stopped');
    }
  }

  void _finalizeSession({required String reason}) {
    final session = _session;
    if (session == null) return;
    _session = null;

    session.updatePosition(
      audioService.position.value.inMilliseconds,
      isPlaying: audioService.isPlaying.value,
    );
    if (session.durationListenedMs <
        PlaybackSessionAccumulator.minimumRecordedMs) {
      return;
    }

    eventBus.emit(
      MudooEvent(
        type: EventTypes.playbackSessionRecorded,
        payload: session.toPayload(reason: reason),
      ),
    );
    Logger.workflow(
      EventTypes.playbackSessionRecorded,
      'Track ${session.trackId}: ${session.durationListenedMs}ms',
    );
  }

  void _onPlayStateChanged() {
    final isPlaying = audioService.isPlaying.value;
    final track = audioService.currentTrack.value;

    if (!isPlaying && track != null) {
      eventBus.emit(
        MudooEvent(
          type: EventTypes.songPaused,
          payload: {
            'trackId': track.id,
            'positionMs': audioService.position.value.inMilliseconds,
          },
        ),
      );
    } else if (isPlaying && track != null) {
      eventBus.emit(
        MudooEvent(
          type: EventTypes.songResumed,
          payload: {
            'trackId': track.id,
            'positionMs': audioService.position.value.inMilliseconds,
          },
        ),
      );
    }
  }

  bool get isAttached => _attached;
}

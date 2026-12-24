import '../event.dart';
import '../event_bus.dart';
import '../event_types.dart';
import '../../../services/unified_audio_service.dart';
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

  AudioEventBridge({required this.eventBus, required this.audioService});

  /// Attach listeners to UnifiedAudioService value notifiers.
  void attach() {
    if (_attached) return;
    _attached = true;

    audioService.currentTrack.addListener(_onTrackChanged);
    audioService.isPlaying.addListener(_onPlayStateChanged);

    Logger.info('AudioEventBridge attached');
  }

  /// Detach all listeners.
  void detach() {
    if (!_attached) return;
    _attached = false;

    audioService.currentTrack.removeListener(_onTrackChanged);
    audioService.isPlaying.removeListener(_onPlayStateChanged);

    Logger.info('AudioEventBridge detached');
  }

  void _onTrackChanged() {
    final track = audioService.currentTrack.value;
    if (track == null) return;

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

    Logger.workflow(EventTypes.songPlayed, 'Track: ${track.title}');
  }

  void _onPlayStateChanged() {
    final isPlaying = audioService.isPlaying.value;
    final track = audioService.currentTrack.value;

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

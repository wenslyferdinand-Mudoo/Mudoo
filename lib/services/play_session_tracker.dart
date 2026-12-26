/// ============================================================
/// PLAY SESSION TRACKER — Confirmed-play state machine
/// ============================================================
/// Pure, deterministic logic deciding WHEN a play counts and
/// HOW LONG a track was actually listened to.
///
/// Rules (mission-critical semantics):
///
///  1. A play is counted ONLY after playback is confirmed — i.e. the
///     « playback ready » signal (`playing && processingState == ready`)
///     is observed for a track activated earlier. This signal drops
///     and rises again on every source (re)load, including continuous
///     playback across track switches where the playing flag never
///     toggles. A load failure never produces a count.
///  2. A count is emitted exactly ONCE per activation —
///     pause/resume cycles and repeated ready notifications never
///     double-count.
///  3. The listened duration accumulates ONLY forward,
///     small position deltas observed while playing.
///     Seeks (jumps > [maxDelta] or backwards) and paused
///     time are never counted as listening time.
///  4. A session finalizes when a different track activates.
///     Sessions that never reached confirmation produce no
///     output at all.
///
/// The class is platform-free and deterministic: time is derived
/// exclusively from the injected position stream values, never
/// from wall-clock reads, which keeps tests reproducible.
/// ============================================================
library play_session_tracker;

class PlaySessionFinalized {
  final String trackId;
  final int listenedMs;
  final double completionPercentage;
  final int trackDurationMs;

  const PlaySessionFinalized({
    required this.trackId,
    required this.listenedMs,
    required this.completionPercentage,
    required this.trackDurationMs,
  });
}

class PlaySessionTracker {
  PlaySessionTracker({
    required this.onPlayConfirmed,
    required this.onSessionFinalized,
    this.maxDelta = const Duration(seconds: 3),
  });

  /// Called exactly once per activation, when playback is confirmed.
  final void Function(String trackId) onPlayConfirmed;

  /// Called when a confirmed session ends (track switch).
  final void Function(PlaySessionFinalized session) onSessionFinalized;

  /// Forward deltas larger than this are treated as seeks, not listening.
  final Duration maxDelta;

  String? _activeTrackId;
  int _activeTrackDurationMs = 0;
  bool _confirmed = false;
  bool _playing = false;
  int _listenedMs = 0;
  Duration? _lastPosition;
  bool _hasActivation = false;

  /// True while a track is activated but playback is not yet confirmed.
  bool get isPendingConfirmation => _hasActivation && !_confirmed;

  /// The currently active track id, if any.
  String? get activeTrackId => _activeTrackId;

  /// Milliseconds listened in the current session so far.
  int get listenedMs => _listenedMs;

  /// A new track became the current track.
  ///
  /// Finalizes the previous session when it was confirmed, then arms
  /// a fresh pending-confirmation state for [trackId].
  void onTrackActivated(String trackId, {required int trackDurationMs}) {
    _finalizeActiveSession();
    _activeTrackId = trackId;
    _activeTrackDurationMs = trackDurationMs;
    _confirmed = false;
    _listenedMs = 0;
    _lastPosition = null;
    _hasActivation = true;
  }

  /// « Playback ready » signal changed — true means audio frames are
  /// really flowing (player playing AND processing state ready).
  ///
  /// The first `true` after an activation confirms the play exactly
  /// once. Later transitions never re-confirm, and transient `false`
  /// values (buffering, pauses) never disarm a pending confirmation.
  void onPlaybackReadyChanged(bool ready) {
    if (!ready) return;
    if (!_hasActivation || _confirmed) return;
    final id = _activeTrackId;
    if (id == null) return;
    _confirmed = true;
    onPlayConfirmed(id);
  }

  /// Playback-playing flag changed — drives listened-time accumulation
  /// only. Confirmation is owned by [onPlaybackReadyChanged].
  void onPlayingChanged(bool playing) {
    _playing = playing;
  }

  /// Position update observed.
  ///
  /// Only forward deltas smaller than [maxDelta] count as listening
  /// time, and only while playing. Everything else just re-baselines.
  void onPosition(Duration position) {
    final last = _lastPosition;
    _lastPosition = position;
    if (!_playing || !_confirmed || last == null) return;

    final delta = position - last;
    if (delta > Duration.zero && delta < maxDelta) {
      _listenedMs += delta.inMilliseconds;
    }
  }

  /// Ends the current session without a successor (stop, dispose).
  /// Confirmed sessions finalize; unconfirmed ones vanish silently.
  void endSession() {
    _finalizeActiveSession();
    _reset();
  }

  void _finalizeActiveSession() {
    if (!_hasActivation || !_confirmed) return;
    final id = _activeTrackId;
    if (id == null) return;

    final durationMs = _activeTrackDurationMs;
    final completion = durationMs > 0
        ? (_listenedMs / durationMs * 100).clamp(0.0, 100.0)
        : 0.0;

    onSessionFinalized(
      PlaySessionFinalized(
        trackId: id,
        listenedMs: _listenedMs,
        completionPercentage: completion,
        trackDurationMs: durationMs,
      ),
    );
  }

  void _reset() {
    _activeTrackId = null;
    _activeTrackDurationMs = 0;
    _confirmed = false;
    _listenedMs = 0;
    _lastPosition = null;
    _hasActivation = false;
  }
}

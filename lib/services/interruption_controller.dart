/// ============================================================
/// INTERRUPTION CONTROLLER — Audio interruption state machine
/// ============================================================
/// Pure, deterministic decision logic for Android audio
/// interruptions (calls, notifications, focus changes).
///
/// Rules (mission-critical semantics):
///
///  1. `pause`/`unknown` interruptions pause playback ONLY when
///     it was actually playing, and REMEMBER that state — the
///     pre-interruption playing flag is the only correct input
///     to the resume decision (reading `isPlaying` after pausing
///     is always false, which made auto-resume dead code).
///  2. `duck` is NOT a pause: playback continues with attenuated
///     volume, and the original volume is restored when the
///     interruption ends.
///  3. An explicit user pause during an interruption cancels the
///     pending auto-resume — the user's choice wins.
///  4. Auto-resume happens at most once per interruption.
///
/// The class is platform-free: it emits intents, the audio service
/// executes them against the real player.
/// ============================================================
library interruption_controller;

/// What the audio service should do after an interruption event.
enum InterruptionAction {
  /// Nothing to do.
  none,

  /// Pause playback (interruption began while playing).
  pausePlayback,

  /// Resume playback (interruption ended, was playing before).
  resumePlayback,
}

class InterruptionController {
  /// Volume multiplier applied while ducked (standard attenuation).
  static const double duckAttenuation = 0.25;

  bool _wasPlayingBeforeInterruption = false;
  bool _ducked = false;

  /// Whether playback was active when the current/past interruption
  /// began. Exposed for diagnostics and tests.
  bool get wasPlayingBeforeInterruption => _wasPlayingBeforeInterruption;

  /// Whether a duck is currently applied.
  bool get isDucked => _ducked;

  /// Effective player volume for [userVolume] given the duck state.
  double effectiveVolume(double userVolume) {
    return _ducked ? userVolume * duckAttenuation : userVolume;
  }

  /// An interruption of type [type] began.
  ///
  /// [isPlaying] must be the CURRENT playing state — captured before
  /// any pause is triggered. [isDuck] mirrors the audio_session
  /// distinction: duck interruptions attenuate, everything else pauses.
  InterruptionAction onInterruptionBegin({
    required bool isPlaying,
    required bool isDuck,
  }) {
    if (isDuck) {
      // Duck: keep playing, only attenuate. No resume bookkeeping —
      // playback never stopped.
      _ducked = true;
      return InterruptionAction.none;
    }

    _wasPlayingBeforeInterruption = isPlaying;
    return isPlaying
        ? InterruptionAction.pausePlayback
        : InterruptionAction.none;
  }

  /// An interruption ended. Returns the action to execute, if any.
  ///
  /// [isDuck] must match the type of the interruption that is ending.
  InterruptionAction onInterruptionEnd({required bool isDuck}) {
    if (isDuck) {
      // Volume restoration is volume math, not an action — the service
      // re-reads effectiveVolume after this call.
      _ducked = false;
      return InterruptionAction.none;
    }

    if (!_wasPlayingBeforeInterruption) return InterruptionAction.none;
    _wasPlayingBeforeInterruption = false;
    return InterruptionAction.resumePlayback;
  }

  /// The user explicitly paused. Any pending auto-resume is cancelled:
  /// the user's choice always wins over automation.
  void onUserPause() {
    _wasPlayingBeforeInterruption = false;
  }

  /// The user explicitly stopped playback or started another track.
  /// Same cancellation semantics as [onUserPause].
  void onUserPlaybackReset() {
    _wasPlayingBeforeInterruption = false;
  }
}

/// Tracks audio-session interruptions and decides whether playback may resume.
///
/// This class is deliberately independent of Flutter and audio_session so its
/// state transitions can be tested deterministically.
class AudioInterruptionController {
  int _activeInterruptionCount = 0;
  bool _resumeAfterFinalInterruption = false;

  bool get isInterrupted => _activeInterruptionCount > 0;

  /// Starts an interruption. The playback state is captured only for the
  /// outermost interruption so overlapping events cannot overwrite it.
  void onInterruptionBegin({required bool wasPlaying}) {
    if (_activeInterruptionCount == 0) {
      _resumeAfterFinalInterruption = wasPlaying;
    }
    _activeInterruptionCount++;
  }

  /// Ends one interruption. Returns true only when the final interruption
  /// ends and playback was active before the interruption sequence began.
  bool onInterruptionEnd() {
    if (_activeInterruptionCount == 0) {
      return false;
    }

    _activeInterruptionCount--;
    if (_activeInterruptionCount > 0) {
      return false;
    }

    final shouldResume = _resumeAfterFinalInterruption;
    _resumeAfterFinalInterruption = false;
    return shouldResume;
  }

  /// Explicit user pause/stop takes precedence over automatic resumption.
  void onUserPauseOrStop() {
    _resumeAfterFinalInterruption = false;
  }
}

/// Tracks audio interruptions so playback resumes only when appropriate.
///
/// This state machine is deliberately independent from platform APIs to keep
/// interruption behavior deterministic and unit-testable.
class AudioInterruptionCoordinator {
  int _activeInterruptions = 0;
  bool _wasPlayingBeforeInterruption = false;
  bool _userPausedDuringInterruption = false;

  bool get isInterrupted => _activeInterruptions > 0;

  /// Returns true only when the first interruption begins while audio plays.
  bool onInterruptionBegin({required bool wasPlaying}) {
    if (_activeInterruptions == 0) {
      _wasPlayingBeforeInterruption = wasPlaying;
      _userPausedDuringInterruption = false;
    }

    _activeInterruptions++;
    return _activeInterruptions == 1 && _wasPlayingBeforeInterruption;
  }

  /// Returns true only when the final active interruption ends and playback
  /// had been active before it, unless the user explicitly paused meanwhile.
  bool onInterruptionEnd() {
    if (_activeInterruptions == 0) return false;

    _activeInterruptions--;
    if (_activeInterruptions > 0) return false;

    final shouldResume =
        _wasPlayingBeforeInterruption && !_userPausedDuringInterruption;
    _reset();
    return shouldResume;
  }

  /// Prevent automatic resume when the user explicitly pauses during a call.
  void onUserPause() {
    if (isInterrupted) {
      _userPausedDuringInterruption = true;
    }
  }

  void reset() => _reset();

  void _reset() {
    _activeInterruptions = 0;
    _wasPlayingBeforeInterruption = false;
    _userPausedDuringInterruption = false;
  }
}

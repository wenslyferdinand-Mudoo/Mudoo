/// Measures forward playback-position deltas without confusing seeks or
/// total track duration with time actually listened to.
class PlaybackSessionAccumulator {
  static const int minimumRecordedMs = 1000;
  static const int maximumPositionDeltaMs = 2000;

  final String trackId;
  final int trackDurationMs;
  final int playedAtMs;
  int _lastPositionMs;
  int _durationListenedMs = 0;

  PlaybackSessionAccumulator({
    required this.trackId,
    required this.trackDurationMs,
    required this.playedAtMs,
    int initialPositionMs = 0,
  }) : _lastPositionMs = initialPositionMs < 0 ? 0 : initialPositionMs;

  int get lastPositionMs => _lastPositionMs;
  int get durationListenedMs => _durationListenedMs;

  void updatePosition(int positionMs, {required bool isPlaying}) {
    if (positionMs < 0) return;

    final deltaMs = positionMs - _lastPositionMs;
    if (isPlaying &&
        deltaMs > 0 &&
        deltaMs <= maximumPositionDeltaMs) {
      _durationListenedMs += deltaMs;
    }
    // A seek or delayed sample is excluded, then becomes the next baseline.
    _lastPositionMs = positionMs;
  }

  Map<String, dynamic> toPayload({required String reason}) => {
    'trackId': trackId,
    'playedAtMs': playedAtMs,
    'durationListenedMs': _durationListenedMs,
    'trackDurationMs': trackDurationMs,
    'source': 'player',
    'reason': reason,
  };
}

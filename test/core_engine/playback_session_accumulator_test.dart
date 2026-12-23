import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core_engine/events/playback_session_accumulator.dart';

void main() {
  group('PlaybackSessionAccumulator', () {
    test('counts only forward position deltas while playback is active', () {
      final session = PlaybackSessionAccumulator(
        trackId: 'track-1',
        trackDurationMs: 240000,
        playedAtMs: 1000,
      );

      session.updatePosition(250, isPlaying: true);
      session.updatePosition(500, isPlaying: true);
      session.updatePosition(750, isPlaying: false);
      session.updatePosition(1000, isPlaying: true);

      expect(session.durationListenedMs, 750);
    });

    test('does not count seek jumps and resumes from the new position', () {
      final session = PlaybackSessionAccumulator(
        trackId: 'track-1',
        trackDurationMs: 240000,
        playedAtMs: 1000,
      );

      session.updatePosition(500, isPlaying: true);
      session.updatePosition(30000, isPlaying: true);
      session.updatePosition(30250, isPlaying: true);
      session.updatePosition(1000, isPlaying: true);
      session.updatePosition(1250, isPlaying: true);

      expect(session.durationListenedMs, 1000);
    });

    test('keeps listened and total track durations in distinct millisecond fields', () {
      final session = PlaybackSessionAccumulator(
        trackId: 'track-1',
        trackDurationMs: 240000,
        playedAtMs: 1000,
      );
      session.updatePosition(250, isPlaying: true);
      session.updatePosition(500, isPlaying: true);

      final payload = session.toPayload(reason: 'track_changed');
      expect(payload['durationListenedMs'], 500);
      expect(payload['trackDurationMs'], 240000);
      expect(payload['playedAtMs'], 1000);
    });
  });
}

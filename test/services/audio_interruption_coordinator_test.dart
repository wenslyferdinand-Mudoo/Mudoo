import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/services/audio_interruption_coordinator.dart';

void main() {
  group('AudioInterruptionCoordinator', () {
    late AudioInterruptionCoordinator coordinator;

    setUp(() {
      coordinator = AudioInterruptionCoordinator();
    });

    test('pauses and resumes only when playback was active before interruption', () {
      expect(
        coordinator.onInterruptionBegin(wasPlaying: true),
        isTrue,
      );
      expect(coordinator.isInterrupted, isTrue);
      expect(coordinator.onInterruptionEnd(), isTrue);
      expect(coordinator.isInterrupted, isFalse);
    });

    test('does not start playback when Mudoo was already paused', () {
      expect(
        coordinator.onInterruptionBegin(wasPlaying: false),
        isFalse,
      );
      expect(coordinator.onInterruptionEnd(), isFalse);
    });

    test('does not resume after the user explicitly pauses during interruption', () {
      coordinator.onInterruptionBegin(wasPlaying: true);
      coordinator.onUserPause();

      expect(coordinator.onInterruptionEnd(), isFalse);
      expect(coordinator.isInterrupted, isFalse);
    });

    test('waits for all overlapping interruptions to end', () {
      expect(
        coordinator.onInterruptionBegin(wasPlaying: true),
        isTrue,
      );
      expect(
        coordinator.onInterruptionBegin(wasPlaying: true),
        isFalse,
      );

      expect(coordinator.onInterruptionEnd(), isFalse);
      expect(coordinator.isInterrupted, isTrue);
      expect(coordinator.onInterruptionEnd(), isTrue);
      expect(coordinator.isInterrupted, isFalse);
    });

    test('ignores an unmatched interruption end', () {
      expect(coordinator.onInterruptionEnd(), isFalse);
      expect(coordinator.isInterrupted, isFalse);
    });

    test('reset clears pending interruption state', () {
      coordinator.onInterruptionBegin(wasPlaying: true);
      coordinator.reset();

      expect(coordinator.isInterrupted, isFalse);
      expect(coordinator.onInterruptionEnd(), isFalse);
    });
  });
}

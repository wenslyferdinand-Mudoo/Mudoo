import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/services/audio_interruption_controller.dart';

void main() {
  group('AudioInterruptionController', () {
    test('resumes after the final interruption when playback was active', () {
      final controller = AudioInterruptionController();

      controller.onInterruptionBegin(wasPlaying: true);

      expect(controller.isInterrupted, isTrue);
      expect(controller.onInterruptionEnd(), isTrue);
      expect(controller.isInterrupted, isFalse);
    });

    test('does not resume when playback was already paused', () {
      final controller = AudioInterruptionController();

      controller.onInterruptionBegin(wasPlaying: false);

      expect(controller.onInterruptionEnd(), isFalse);
    });

    test('waits for all overlapping interruptions to end', () {
      final controller = AudioInterruptionController();

      controller.onInterruptionBegin(wasPlaying: true);
      controller.onInterruptionBegin(wasPlaying: false);

      expect(controller.onInterruptionEnd(), isFalse);
      expect(controller.isInterrupted, isTrue);
      expect(controller.onInterruptionEnd(), isTrue);
      expect(controller.isInterrupted, isFalse);
    });

    test('does not automatically resume after an explicit user pause', () {
      final controller = AudioInterruptionController();

      controller.onInterruptionBegin(wasPlaying: true);
      controller.onUserPauseOrStop();

      expect(controller.onInterruptionEnd(), isFalse);
    });

    test('ignores an unmatched interruption end', () {
      final controller = AudioInterruptionController();

      expect(controller.onInterruptionEnd(), isFalse);
      expect(controller.isInterrupted, isFalse);
    });

    test('resets the resume decision for the next interruption sequence', () {
      final controller = AudioInterruptionController();

      controller.onInterruptionBegin(wasPlaying: true);
      expect(controller.onInterruptionEnd(), isTrue);

      controller.onInterruptionBegin(wasPlaying: false);
      expect(controller.onInterruptionEnd(), isFalse);
    });
  });
}

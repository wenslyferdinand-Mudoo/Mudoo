import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/services/interruption_controller.dart';

void main() {
  late InterruptionController controller;

  setUp(() {
    controller = InterruptionController();
  });

  group('pause interruption (appel téléphonique)', () {
    test('lecture en cours → pause demandée + état mémorisé', () {
      final action = controller.onInterruptionBegin(
        isPlaying: true,
        isDuck: false,
      );
      expect(action, InterruptionAction.pausePlayback);
      expect(controller.wasPlayingBeforeInterruption, isTrue);
    });

    test('lecture déjà arrêtée → aucune action, pas de reprise plus tard', () {
      final action = controller.onInterruptionBegin(
        isPlaying: false,
        isDuck: false,
      );
      expect(action, InterruptionAction.none);
      expect(controller.wasPlayingBeforeInterruption, isFalse);
      expect(
        controller.onInterruptionEnd(isDuck: false),
        InterruptionAction.none,
      );
    });

    test('fin d’interruption → reprise exactement une fois', () {
      controller.onInterruptionBegin(isPlaying: true, isDuck: false);
      expect(
        controller.onInterruptionEnd(isDuck: false),
        InterruptionAction.resumePlayback,
      );
      // A repeated end event must NOT resume again:
      expect(
        controller.onInterruptionEnd(isDuck: false),
        InterruptionAction.none,
      );
    });

    test('pause utilisateur pendant l’interruption annule la reprise auto', () {
      controller.onInterruptionBegin(isPlaying: true, isDuck: false);
      controller.onUserPause();
      expect(
        controller.onInterruptionEnd(isDuck: false),
        InterruptionAction.none,
      );
    });

    test(
      'changement de piste pendant l’interruption annule la reprise auto',
      () {
        controller.onInterruptionBegin(isPlaying: true, isDuck: false);
        controller.onUserPlaybackReset();
        expect(
          controller.onInterruptionEnd(isDuck: false),
          InterruptionAction.none,
        );
      },
    );

    test('régression D9 — la reprise dépend de l’état PRÉ-interruption', () {
      // Before the fix, the resume condition read isPlaying AFTER
      // pausing — always false — so auto-resume never fired.
      controller.onInterruptionBegin(isPlaying: true, isDuck: false);
      // Simulate: the pause executed, isPlaying is now false.
      // The decision must still be resume:
      expect(
        controller.onInterruptionEnd(isDuck: false),
        InterruptionAction.resumePlayback,
      );
    });
  });

  group('duck interruption (notification, navigation)', () {
    test('duck ne pause JAMAIS la lecture', () {
      final action = controller.onInterruptionBegin(
        isPlaying: true,
        isDuck: true,
      );
      expect(action, InterruptionAction.none);
      expect(controller.isDucked, isTrue);
    });

    test('duck atténue le volume à 25%', () {
      controller.onInterruptionBegin(isPlaying: true, isDuck: true);
      expect(controller.effectiveVolume(1.0), closeTo(0.25, 0.001));
      expect(controller.effectiveVolume(0.8), closeTo(0.2, 0.001));
    });

    test('fin de duck restaure le volume utilisateur', () {
      controller.onInterruptionBegin(isPlaying: true, isDuck: true);
      controller.onInterruptionEnd(isDuck: true);
      expect(controller.isDucked, isFalse);
      expect(controller.effectiveVolume(1.0), 1.0);
      expect(controller.effectiveVolume(0.8), 0.8);
    });

    test('duck ne déclenche PAS de reprise à la fin (jamais mis en pause)', () {
      controller.onInterruptionBegin(isPlaying: true, isDuck: true);
      expect(
        controller.onInterruptionEnd(isDuck: true),
        InterruptionAction.none,
      );
    });

    test('volume utilisateur modifié pendant le duck reste atténué', () {
      controller.onInterruptionBegin(isPlaying: true, isDuck: true);
      // User lowers volume mid-duck: attenuation still applies.
      expect(controller.effectiveVolume(0.4), closeTo(0.1, 0.001));
    });
  });

  group('séquences combinées', () {
    test('duck puis fin duck puis pause-call puis fin — états cohérents', () {
      controller.onInterruptionBegin(isPlaying: true, isDuck: true);
      controller.onInterruptionEnd(isDuck: true);
      expect(controller.isDucked, isFalse);

      final a = controller.onInterruptionBegin(isPlaying: true, isDuck: false);
      expect(a, InterruptionAction.pausePlayback);
      expect(
        controller.onInterruptionEnd(isDuck: false),
        InterruptionAction.resumePlayback,
      );
    });

    test('deux interruptions pause successives — chaque cycle indépendant', () {
      controller.onInterruptionBegin(isPlaying: true, isDuck: false);
      controller.onInterruptionEnd(isDuck: false);

      // Second interruption while playing again:
      final action = controller.onInterruptionBegin(
        isPlaying: true,
        isDuck: false,
      );
      expect(action, InterruptionAction.pausePlayback);
      expect(
        controller.onInterruptionEnd(isDuck: false),
        InterruptionAction.resumePlayback,
      );
    });
  });
}

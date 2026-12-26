import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/services/play_session_tracker.dart';

void main() {
  late List<String> confirmed;
  late List<PlaySessionFinalized> finalized;
  late PlaySessionTracker tracker;

  /// Simulates a real playback start: player playing + processing ready.
  void simulatePlaybackStart() {
    tracker.onPlayingChanged(true);
    tracker.onPlaybackReadyChanged(true);
  }

  setUp(() {
    confirmed = [];
    finalized = [];
    tracker = PlaySessionTracker(
      onPlayConfirmed: confirmed.add,
      onSessionFinalized: finalized.add,
    );
  });

  group('confirmation du démarrage', () {
    test('activation + playback ready → exactement 1 confirmation', () {
      tracker.onTrackActivated('t1', trackDurationMs: 200000);
      simulatePlaybackStart();
      expect(confirmed, ['t1']);
    });

    test('playing=true SEUL (encore en buffering) ne confirme pas', () {
      tracker.onTrackActivated('t1', trackDurationMs: 200000);
      tracker.onPlayingChanged(true);
      // playbackReady still false — source not ready yet.
      expect(confirmed, isEmpty);
      // Then the source becomes ready:
      tracker.onPlaybackReadyChanged(true);
      expect(confirmed, ['t1']);
    });

    test('jamais de confirmation sans playback ready (échec de lecture)', () {
      tracker.onTrackActivated('t1', trackDurationMs: 200000);
      // Simulated load failure: ready never becomes true.
      tracker.onPlayingChanged(false);
      tracker.onPlaybackReadyChanged(false);
      tracker.onPlayingChanged(false);
      expect(confirmed, isEmpty);
      // And switching away finalizes nothing.
      tracker.onTrackActivated('t2', trackDurationMs: 100000);
      expect(finalized, isEmpty);
      expect(confirmed, isEmpty);
    });

    test('événements ready répétés ne comptent pas en double', () {
      tracker.onTrackActivated('t1', trackDurationMs: 200000);
      simulatePlaybackStart();
      tracker.onPlaybackReadyChanged(true);
      tracker.onPlaybackReadyChanged(true);
      expect(confirmed, ['t1']);
    });

    test('pause/reprise ne double-compte pas', () {
      tracker.onTrackActivated('t1', trackDurationMs: 200000);
      simulatePlaybackStart();
      // Pause:
      tracker.onPlayingChanged(false);
      tracker.onPlaybackReadyChanged(false);
      // Resume:
      tracker.onPlayingChanged(true);
      tracker.onPlaybackReadyChanged(true);
      expect(confirmed, ['t1']);
    });

    test(
      'états transitoires pendant le chargement ne désarment pas le pending',
      () {
        tracker.onTrackActivated('t1', trackDurationMs: 200000);
        // just_audio transient states during load/buffering:
        tracker.onPlaybackReadyChanged(false);
        tracker.onPlayingChanged(false);
        tracker.onPlaybackReadyChanged(false);
        // Playback actually starts:
        simulatePlaybackStart();
        expect(confirmed, ['t1']);
      },
    );

    test(
      'changement de piste avant confirmation → zéro écoute pour la première',
      () {
        tracker.onTrackActivated('t1', trackDurationMs: 200000);
        // User skips before playback ever starts:
        tracker.onTrackActivated('t2', trackDurationMs: 100000);
        simulatePlaybackStart();
        expect(confirmed, ['t2']);
        expect(finalized, isEmpty);
      },
    );

    test('chaque activation confirmée compte une fois (A→B)', () {
      tracker.onTrackActivated('t1', trackDurationMs: 200000);
      simulatePlaybackStart();
      tracker.onTrackActivated('t2', trackDurationMs: 100000);
      // Continuous playback: processing drops to loading then back to
      // ready — the playing flag may never toggle at all.
      tracker.onPlaybackReadyChanged(false);
      tracker.onPlaybackReadyChanged(true);
      expect(confirmed, ['t1', 't2']);
    });

    test(
      'lecture continue sans toggle de playing : la piste B est confirmée',
      () {
        // Regression test for the device-observed defect: during a
        // continuous A→B transition isPlaying stays true, so no
        // playing-change event fires for B. Only the ready signal
        // (dropping to loading then rising back) can confirm B.
        tracker.onTrackActivated('t1', trackDurationMs: 200000);
        simulatePlaybackStart();
        expect(confirmed, ['t1']);

        tracker.onTrackActivated('t2', trackDurationMs: 100000);
        // NO onPlayingChanged events at all — playback never paused.
        tracker.onPlaybackReadyChanged(false); // reloading new source
        tracker.onPlaybackReadyChanged(true); // new source ready
        expect(confirmed, ['t1', 't2']);
      },
    );
  });

  group('durée réellement écoutée', () {
    test('accumule uniquement les deltas avant pendant la lecture', () {
      tracker.onTrackActivated('t1', trackDurationMs: 200000);
      simulatePlaybackStart();
      tracker.onPosition(Duration.zero);
      tracker.onPosition(const Duration(milliseconds: 500));
      tracker.onPosition(const Duration(milliseconds: 1000));
      tracker.onPosition(const Duration(milliseconds: 1500));
      expect(tracker.listenedMs, 1500);
    });

    test('le temps en pause ne compte pas', () {
      tracker.onTrackActivated('t1', trackDurationMs: 200000);
      simulatePlaybackStart();
      tracker.onPosition(Duration.zero);
      tracker.onPosition(const Duration(seconds: 1));
      tracker.onPlayingChanged(false); // pause at 1s
      // Position stream can keep emitting while paused:
      tracker.onPosition(const Duration(seconds: 1));
      tracker.onPosition(const Duration(seconds: 1));
      tracker.onPlayingChanged(true); // resume
      tracker.onPosition(const Duration(seconds: 2));
      expect(tracker.listenedMs, 2000);
    });

    test('un seek avant ne compte pas comme écoute', () {
      tracker.onTrackActivated('t1', trackDurationMs: 200000);
      simulatePlaybackStart();
      tracker.onPosition(Duration.zero);
      tracker.onPosition(const Duration(seconds: 1));
      // Seek forward 60s (delta >> 3s → rejected):
      tracker.onPosition(const Duration(seconds: 61));
      tracker.onPosition(const Duration(seconds: 62));
      expect(tracker.listenedMs, 2000);
    });

    test('un seek arrière ne compte pas et ne soustrait pas', () {
      tracker.onTrackActivated('t1', trackDurationMs: 200000);
      simulatePlaybackStart();
      tracker.onPosition(Duration.zero);
      tracker.onPosition(const Duration(seconds: 2));
      // Seek backwards:
      tracker.onPosition(const Duration(seconds: 1));
      tracker.onPosition(const Duration(milliseconds: 1500));
      expect(tracker.listenedMs, 2500);
    });

    test('finalisation rapporte la durée mesurée et le taux de complétion', () {
      tracker.onTrackActivated('t1', trackDurationMs: 10000);
      simulatePlaybackStart();
      tracker.onPosition(Duration.zero);
      tracker.onPosition(const Duration(seconds: 1));
      tracker.onPosition(const Duration(seconds: 2));
      tracker.onPosition(const Duration(seconds: 3));
      tracker.onPosition(const Duration(seconds: 4));
      tracker.onPosition(const Duration(seconds: 5));
      // Switch to another track:
      tracker.onTrackActivated('t2', trackDurationMs: 10000);

      expect(finalized, hasLength(1));
      final session = finalized.first;
      expect(session.trackId, 't1');
      expect(session.listenedMs, 5000);
      expect(session.completionPercentage, closeTo(50.0, 0.01));
      expect(session.trackDurationMs, 10000);
    });

    test('complétion bornée à 100%', () {
      tracker.onTrackActivated('t1', trackDurationMs: 2000);
      simulatePlaybackStart();
      tracker.onPosition(Duration.zero);
      tracker.onPosition(const Duration(seconds: 1));
      tracker.onPosition(const Duration(seconds: 2));
      // Track keeps playing past nominal duration (inaccurate metadata):
      tracker.onPosition(const Duration(seconds: 3));
      tracker.endSession();
      expect(finalized.first.completionPercentage, 100.0);
    });

    test('endSession sans confirmation ne produit rien', () {
      tracker.onTrackActivated('t1', trackDurationMs: 200000);
      tracker.endSession();
      expect(finalized, isEmpty);
      expect(confirmed, isEmpty);
    });

    test('durée de piste inconnue (0) → complétion 0 sans crash', () {
      tracker.onTrackActivated('t1', trackDurationMs: 0);
      simulatePlaybackStart();
      tracker.onPosition(Duration.zero);
      tracker.onPosition(const Duration(seconds: 1));
      tracker.endSession();
      expect(finalized.first.listenedMs, 1000);
      expect(finalized.first.completionPercentage, 0.0);
    });
  });
}

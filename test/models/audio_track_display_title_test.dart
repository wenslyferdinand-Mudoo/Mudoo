import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';

AudioTrack _track({required String title, String path = '/music/track.mp3'}) {
  return AudioTrack(
    id: 'track-1',
    path: path,
    title: title,
    durationMs: 180000,
  );
}

void main() {
  group('AudioTrack.displayTitle', () {
    test('normalizes filename-like metadata and removes audio extension', () {
      expect(
        _track(
          title: 'HOLD_ON_(FRENCH_VERSION)_CHORD_OVERSTREET.mp3',
        ).displayTitle,
        'HOLD ON (FRENCH VERSION) CHORD OVERSTREET',
      );
    });

    test('preserves ordinary metadata titles', () {
      expect(_track(title: 'Hold On').displayTitle, 'Hold On');
    });

    test('uses a readable filename when metadata is unavailable', () {
      expect(
        _track(
          title: 'Unknown Title',
          path: '/storage/music/LOST_IN_SPACE.flac',
        ).displayTitle,
        'LOST IN SPACE',
      );
    });
  });
}

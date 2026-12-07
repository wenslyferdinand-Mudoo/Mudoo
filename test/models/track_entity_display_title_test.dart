import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/track_entity.dart';

TrackEntity _track({required String title, String path = '/music/track.mp3'}) {
  return TrackEntity(
    id: 'track-1',
    path: path,
    title: title,
    artist: 'Artist',
    album: 'Album',
    duration: Duration.zero,
  );
}

void main() {
  group('TrackEntity.displayTitle', () {
    test('normalizes filename-like underscores and removes audio extension', () {
      expect(
        _track(title: 'HOLD_ON_(FRENCH_VERSION)_CHORD_OVERSTREET.mp3')
            .displayTitle,
        'HOLD ON (FRENCH VERSION) CHORD OVERSTREET',
      );
    });

    test('preserves ordinary metadata titles', () {
      expect(_track(title: 'Hold On').displayTitle, 'Hold On');
    });

    test('uses and normalizes the filename when metadata is unavailable', () {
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

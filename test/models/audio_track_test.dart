import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';

void main() {
  group('AudioTrack Performance & Field Computation Tests', () {
    test('extracts display title correctly from Unix path when title is empty', () {
      final track = AudioTrack(
        id: '1',
        path: '/storage/emulated/0/Music/MySong.mp3',
        title: '',
        durationMs: 180000,
      );

      expect(track.displayTitle, equals('MySong'));
      expect(track.searchString, contains('mysong'));
    });

    test('extracts display title correctly from Windows path when title is Unknown Title', () {
      final track = AudioTrack(
        id: '2',
        path: r'C:\Users\Music\SubFolder\TrackName.flac',
        title: 'Unknown Title',
        durationMs: 200000,
      );

      expect(track.displayTitle, equals('TrackName'));
      expect(track.searchString, contains('trackname'));
    });

    test('preserves explicit title if present', () {
      final track = AudioTrack(
        id: '3',
        path: '/music/song.mp3',
        title: 'Custom Title',
        artist: 'Artist Name',
        album: 'Album Name',
        genre: 'Pop',
        durationMs: 150000,
      );

      expect(track.displayTitle, equals('Custom Title'));
      expect(track.searchString, equals('custom title artist name album name pop'));
    });

    test('handles hidden files or files starting with dot correctly', () {
      final track = AudioTrack(
        id: '4',
        path: '/music/.hidden_file',
        title: '',
        durationMs: 10000,
      );

      expect(track.displayTitle, equals('.hidden_file'));
    });

    test('benchmark instantiation of 10,000 AudioTrack objects', () {
      final stopwatch = Stopwatch()..start();
      for (var i = 0; i < 10000; i++) {
        AudioTrack(
          id: '$i',
          path: '/sdcard/music/folder_$i/track_$i.mp3',
          title: i % 2 == 0 ? '' : 'Song $i',
          artist: 'Artist $i',
          album: 'Album $i',
          genre: 'Genre $i',
          durationMs: 200000,
        );
      }
      stopwatch.stop();

      // Ensure creation of 10,000 tracks completes smoothly
      expect(stopwatch.elapsedMilliseconds, lessThan(1000));
    });
  });
}

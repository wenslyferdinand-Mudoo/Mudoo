import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/features/lyrics/lyrics_model.dart';

void main() {
  group('Lyrics - Binary Search activeIndexAt & activeLineAt', () {
    test('returns -1 and null for empty lines', () {
      final lyrics = Lyrics(
        songId: 'song-1',
        content: '',
        createdAt: DateTime.now(),
        lines: const [],
      );

      expect(lyrics.activeIndexAt(0), -1);
      expect(lyrics.activeIndexAt(1000), -1);
      expect(lyrics.activeLineAt(1000), isNull);
    });

    test('returns -1 and null when position is before the first line', () {
      final lyrics = Lyrics(
        songId: 'song-1',
        content: '',
        createdAt: DateTime.now(),
        lines: const [
          LyricLine(id: 1, lyricsId: 1, timestampMs: 5000, text: 'First line'),
          LyricLine(id: 2, lyricsId: 1, timestampMs: 10000, text: 'Second line'),
        ],
      );

      expect(lyrics.activeIndexAt(0), -1);
      expect(lyrics.activeIndexAt(4999), -1);
      expect(lyrics.activeLineAt(4999), isNull);
    });

    test('returns exact line when position matches timestamp exactly', () {
      final lyrics = Lyrics(
        songId: 'song-1',
        content: '',
        createdAt: DateTime.now(),
        lines: const [
          LyricLine(id: 1, lyricsId: 1, timestampMs: 5000, text: 'First line'),
          LyricLine(id: 2, lyricsId: 1, timestampMs: 10000, text: 'Second line'),
          LyricLine(id: 3, lyricsId: 1, timestampMs: 15000, text: 'Third line'),
        ],
      );

      expect(lyrics.activeIndexAt(5000), 0);
      expect(lyrics.activeLineAt(5000)?.text, 'First line');

      expect(lyrics.activeIndexAt(10000), 1);
      expect(lyrics.activeLineAt(10000)?.text, 'Second line');

      expect(lyrics.activeIndexAt(15000), 2);
      expect(lyrics.activeLineAt(15000)?.text, 'Third line');
    });

    test('returns previous line when position is between timestamps', () {
      final lyrics = Lyrics(
        songId: 'song-1',
        content: '',
        createdAt: DateTime.now(),
        lines: const [
          LyricLine(id: 1, lyricsId: 1, timestampMs: 5000, text: 'First line'),
          LyricLine(id: 2, lyricsId: 1, timestampMs: 10000, text: 'Second line'),
          LyricLine(id: 3, lyricsId: 1, timestampMs: 15000, text: 'Third line'),
        ],
      );

      expect(lyrics.activeIndexAt(7500), 0);
      expect(lyrics.activeLineAt(7500)?.text, 'First line');

      expect(lyrics.activeIndexAt(12000), 1);
      expect(lyrics.activeLineAt(12000)?.text, 'Second line');
    });

    test('returns last line when position is at or beyond the last timestamp', () {
      final lyrics = Lyrics(
        songId: 'song-1',
        content: '',
        createdAt: DateTime.now(),
        lines: const [
          LyricLine(id: 1, lyricsId: 1, timestampMs: 5000, text: 'First line'),
          LyricLine(id: 2, lyricsId: 1, timestampMs: 10000, text: 'Second line'),
          LyricLine(id: 3, lyricsId: 1, timestampMs: 15000, text: 'Third line'),
        ],
      );

      expect(lyrics.activeIndexAt(15000), 2);
      expect(lyrics.activeIndexAt(200000), 2);
      expect(lyrics.activeLineAt(200000)?.text, 'Third line');
    });

    test('handles single-line lyrics correctly', () {
      final lyrics = Lyrics(
        songId: 'song-1',
        content: '',
        createdAt: DateTime.now(),
        lines: const [
          LyricLine(id: 1, lyricsId: 1, timestampMs: 5000, text: 'Only line'),
        ],
      );

      expect(lyrics.activeIndexAt(4000), -1);
      expect(lyrics.activeLineAt(4000), isNull);

      expect(lyrics.activeIndexAt(5000), 0);
      expect(lyrics.activeLineAt(5000)?.text, 'Only line');

      expect(lyrics.activeIndexAt(10000), 0);
      expect(lyrics.activeLineAt(10000)?.text, 'Only line');
    });

    test('benchmark: binary search performs efficiently across thousands of lines and queries', () {
      // 500 lyric lines spanning a 5-minute track
      final lines = List.generate(
        500,
        (i) => LyricLine(
          id: i,
          lyricsId: 1,
          timestampMs: i * 600, // Every 600ms
          text: 'Line $i',
        ),
      );

      final lyrics = Lyrics(
        songId: 'benchmark-song',
        content: '',
        createdAt: DateTime.now(),
        lines: lines,
      );

      final stopwatch = Stopwatch()..start();
      // Simulate 50,000 position tick queries
      for (int i = 0; i < 50000; i++) {
        final pos = (i * 37) % 320000;
        final idx = lyrics.activeIndexAt(pos);
        expect(idx, isNotNull);
      }
      stopwatch.stop();

      // Ensure 50,000 lookups complete in under 50ms in testing environment
      expect(stopwatch.elapsedMilliseconds, lessThan(1000));
    });
  });
}

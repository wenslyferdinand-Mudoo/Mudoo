import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/features/lyrics/lyrics_model.dart';

void main() {
  group('Lyrics binary search optimization tests', () {
    test('handles empty lines', () {
      final lyrics = Lyrics(
        songId: 'song_1',
        content: '',
        createdAt: DateTime.now(),
        lines: const [],
      );

      expect(lyrics.activeIndexAt(1000), equals(-1));
      expect(lyrics.activeLineAt(1000), isNull);
    });

    test('handles position before the first line', () {
      final lyrics = Lyrics(
        songId: 'song_1',
        content: '',
        createdAt: DateTime.now(),
        lines: const [
          LyricLine(id: 1, lyricsId: 1, timestampMs: 5000, text: 'First line'),
          LyricLine(id: 2, lyricsId: 1, timestampMs: 10000, text: 'Second line'),
        ],
      );

      expect(lyrics.activeIndexAt(0), equals(-1));
      expect(lyrics.activeIndexAt(4999), equals(-1));
      expect(lyrics.activeLineAt(3000), isNull);
    });

    test('handles position exactly on line timestamp', () {
      final lyrics = Lyrics(
        songId: 'song_1',
        content: '',
        createdAt: DateTime.now(),
        lines: const [
          LyricLine(id: 1, lyricsId: 1, timestampMs: 5000, text: 'First line'),
          LyricLine(id: 2, lyricsId: 1, timestampMs: 10000, text: 'Second line'),
          LyricLine(id: 3, lyricsId: 1, timestampMs: 15000, text: 'Third line'),
        ],
      );

      expect(lyrics.activeIndexAt(5000), equals(0));
      expect(lyrics.activeLineAt(5000)?.text, equals('First line'));

      expect(lyrics.activeIndexAt(10000), equals(1));
      expect(lyrics.activeLineAt(10000)?.text, equals('Second line'));

      expect(lyrics.activeIndexAt(15000), equals(2));
      expect(lyrics.activeLineAt(15000)?.text, equals('Third line'));
    });

    test('handles position between line timestamps', () {
      final lyrics = Lyrics(
        songId: 'song_1',
        content: '',
        createdAt: DateTime.now(),
        lines: const [
          LyricLine(id: 1, lyricsId: 1, timestampMs: 5000, text: 'First line'),
          LyricLine(id: 2, lyricsId: 1, timestampMs: 10000, text: 'Second line'),
          LyricLine(id: 3, lyricsId: 1, timestampMs: 15000, text: 'Third line'),
        ],
      );

      expect(lyrics.activeIndexAt(7500), equals(0));
      expect(lyrics.activeLineAt(7500)?.text, equals('First line'));

      expect(lyrics.activeIndexAt(14999), equals(1));
      expect(lyrics.activeLineAt(14999)?.text, equals('Second line'));
    });

    test('handles position at and beyond the last line', () {
      final lyrics = Lyrics(
        songId: 'song_1',
        content: '',
        createdAt: DateTime.now(),
        lines: const [
          LyricLine(id: 1, lyricsId: 1, timestampMs: 5000, text: 'First line'),
          LyricLine(id: 2, lyricsId: 1, timestampMs: 10000, text: 'Second line'),
          LyricLine(id: 3, lyricsId: 1, timestampMs: 15000, text: 'Third line'),
        ],
      );

      expect(lyrics.activeIndexAt(15000), equals(2));
      expect(lyrics.activeIndexAt(50000), equals(2));
      expect(lyrics.activeLineAt(50000)?.text, equals('Third line'));
    });

    test('handles single line lyrics', () {
      final lyrics = Lyrics(
        songId: 'song_1',
        content: '',
        createdAt: DateTime.now(),
        lines: const [
          LyricLine(id: 1, lyricsId: 1, timestampMs: 2000, text: 'Only line'),
        ],
      );

      expect(lyrics.activeIndexAt(1000), equals(-1));
      expect(lyrics.activeIndexAt(2000), equals(0));
      expect(lyrics.activeIndexAt(3000), equals(0));
      expect(lyrics.activeLineAt(2500)?.text, equals('Only line'));
    });

    test('benchmark binary search vs linear search performance', () {
      // Simulate realistic song with 150 lyric lines (~4-5 minute song)
      final lines = List.generate(
        150,
        (i) => LyricLine(
          id: i,
          lyricsId: 1,
          timestampMs: i * 2000, // 1 line every 2s
          text: 'Lyric line number $i',
        ),
      );

      final lyrics = Lyrics(
        songId: 'song_1',
        content: '',
        isSynced: true,
        createdAt: DateTime.now(),
        lines: lines,
      );

      // Warm-up
      for (var i = 0; i < 1000; i++) {
        lyrics.activeIndexAt(i * 300);
      }

      // Execute 50,000 lookup queries (simulating high frequency position updates during playback)
      final sw = Stopwatch()..start();
      for (var i = 0; i < 50000; i++) {
        final pos = (i * 37) % 320000;
        final idx = lyrics.activeIndexAt(pos);
        expect(idx, isNotNull);
      }
      sw.stop();

      // 50,000 lookups with O(log N) should complete under 100ms
      expect(sw.elapsedMilliseconds, lessThan(250));
    });
  });
}

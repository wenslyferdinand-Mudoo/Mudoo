import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/providers/library_provider.dart';

void main() {
  group('Home track search filtering', () {
    final tracks = [
      AudioTrack(
        id: '1',
        path: '/music/compas-song.mp3',
        title: 'Compas Song',
        artist: 'Jean Artist',
        album: 'Island',
        durationMs: 180000,
        genre: 'Compas',
      ),
      AudioTrack(
        id: '2',
        path: '/music/gospel-song.mp3',
        title: 'Gospel Song',
        artist: 'Choir',
        album: 'Praise',
        durationMs: 210000,
        genre: 'Gospel',
      ),
    ];

    test('matches title, artist, album and genre without case sensitivity', () {
      expect(filterTracksByQuery(tracks, ' COMPAS ').map((t) => t.id), ['1']);
      expect(filterTracksByQuery(tracks, 'choir').map((t) => t.id), ['2']);
      expect(filterTracksByQuery(tracks, 'praise').map((t) => t.id), ['2']);
      expect(filterTracksByQuery(tracks, 'gospel').map((t) => t.id), ['2']);
    });

    test('empty query returns every track', () {
      expect(filterTracksByQuery(tracks, '').map((t) => t.id), ['1', '2']);
      expect(filterTracksByQuery(tracks, '   ').map((t) => t.id), ['1', '2']);
    });

    test('unmatched query returns no tracks', () {
      expect(filterTracksByQuery(tracks, 'not-found'), isEmpty);
    });
  });

  group('Genre Indexing Helpers', () {
    test('normalizeGenreToken trims and capitalizes first letter', () {
      expect(normalizeGenreToken('  rock  '), 'Rock');
      expect(normalizeGenreToken('pop'), 'Pop');
      expect(normalizeGenreToken('jazz'), 'Jazz');
    });

    test('normalizeGenreToken applies aliases', () {
      expect(normalizeGenreToken('hiphop'), 'Hip Hop');
      expect(normalizeGenreToken('hip-hop'), 'Hip Hop');
      expect(normalizeGenreToken('rnb'), 'R&B');
      expect(normalizeGenreToken('r&b'), 'R&B');
      expect(normalizeGenreToken('edm'), 'EDM');
      expect(normalizeGenreToken('afro beat'), 'Afrobeat');
    });

    test('normalizeGenreToken returns empty for whitespace', () {
      expect(normalizeGenreToken('   '), '');
      expect(normalizeGenreToken(''), '');
    });

    test('splitAndNormalizeGenres splits by delimiters', () {
      expect(
        splitAndNormalizeGenres('Pop/Rock'),
        ['Pop', 'Rock'],
      );
      expect(
        splitAndNormalizeGenres('Compas;Zouk'),
        ['Compas', 'Zouk'],
      );
      expect(
        splitAndNormalizeGenres('Hip Hop, R&B'),
        ['Hip Hop', 'R&B'],
      );
    });

    test('splitAndNormalizeGenres normalizes each token', () {
      expect(
        splitAndNormalizeGenres('  pop /  rock  '),
        ['Pop', 'Rock'],
      );
      expect(
        splitAndNormalizeGenres('hiphop/rnb'),
        ['Hip Hop', 'R&B'],
      );
    });

    test('splitAndNormalizeGenres deduplicates', () {
      expect(
        splitAndNormalizeGenres('Pop/Pop/Rock/Pop'),
        ['Pop', 'Rock'],
      );
    });

    test('splitAndNormalizeGenres handles empty and null-like', () {
      expect(splitAndNormalizeGenres(''), []);
      expect(splitAndNormalizeGenres('   '), []);
      expect(splitAndNormalizeGenres(';;;'), []);
    });

    test('buildGenreIndex creates O(1) lookup map', () {
      final tracks = [
        AudioTrack(
          id: '1',
          path: '/music/song1.mp3',
          title: 'Song 1',
          artist: 'Artist 1',
          durationMs: 180000,
          genre: 'Pop',
        ),
        AudioTrack(
          id: '2',
          path: '/music/song2.mp3',
          title: 'Song 2',
          artist: 'Artist 2',
          durationMs: 180000,
          genre: 'Rock',
        ),
        AudioTrack(
          id: '3',
          path: '/music/song3.mp3',
          title: 'Song 3',
          artist: 'Artist 3',
          durationMs: 180000,
          genre: 'Pop',
        ),
      ];

      final index = buildGenreIndex(tracks, includeUnknown: false);

      expect(index.keys, contains('Pop'));
      expect(index.keys, contains('Rock'));
      expect(index['Pop']!.length, 2);
      expect(index['Rock']!.length, 1);
      expect(index['Pop']![0].title, 'Song 1');
      expect(index['Pop']![1].title, 'Song 3');
    });

    test('buildGenreIndex supports multi-genre tracks', () {
      final tracks = [
        AudioTrack(
          id: '1',
          path: '/music/song1.mp3',
          title: 'Song 1',
          artist: 'Artist 1',
          durationMs: 180000,
          genre: 'Pop/Rock',
        ),
        AudioTrack(
          id: '2',
          path: '/music/song2.mp3',
          title: 'Song 2',
          artist: 'Artist 2',
          durationMs: 180000,
          genre: 'Compas;Zouk',
        ),
      ];

      final index = buildGenreIndex(tracks, includeUnknown: false);

      expect(index['Pop']!.length, 1);
      expect(index['Rock']!.length, 1);
      expect(index['Compas']!.length, 1);
      expect(index['Zouk']!.length, 1);
      expect(index['Pop']![0].id, '1');
      expect(index['Rock']![0].id, '1');
    });

    test('buildGenreIndex includes Unknown when requested', () {
      final tracks = [
        AudioTrack(
          id: '1',
          path: '/music/song1.mp3',
          title: 'Song 1',
          artist: 'Artist 1',
          durationMs: 180000,
          genre: 'Pop',
        ),
        AudioTrack(
          id: '2',
          path: '/music/song2.mp3',
          title: 'Song 2',
          artist: 'Artist 2',
          durationMs: 180000,
          genre: '',
        ),
        AudioTrack(
          id: '3',
          path: '/music/song3.mp3',
          title: 'Song 3',
          artist: 'Artist 3',
          durationMs: 180000,
          genre: null,
        ),
      ];

      final index = buildGenreIndex(tracks, includeUnknown: true);

      expect(index.keys, contains('Unknown'));
      expect(index['Unknown']!.length, 2);
      expect(index['Unknown']![0].id, '2');
      expect(index['Unknown']![1].id, '3');
    });

    test('buildGenreIndex excludes Unknown when not requested', () {
      final tracks = [
        AudioTrack(
          id: '1',
          path: '/music/song1.mp3',
          title: 'Song 1',
          artist: 'Artist 1',
          durationMs: 180000,
          genre: 'Pop',
        ),
        AudioTrack(
          id: '2',
          path: '/music/song2.mp3',
          title: 'Song 2',
          artist: 'Artist 2',
          durationMs: 180000,
          genre: '',
        ),
      ];

      final index = buildGenreIndex(tracks, includeUnknown: false);

      expect(index.keys, isNot(contains('Unknown')));
      expect(index['Pop']!.length, 1);
    });

    test('buildGenreIndex sorts tracks by displayTitle', () {
      final tracks = [
        AudioTrack(
          id: '1',
          path: '/music/song1.mp3',
          title: 'Zebra',
          artist: 'Artist',
          durationMs: 180000,
          genre: 'Pop',
        ),
        AudioTrack(
          id: '2',
          path: '/music/song2.mp3',
          title: 'Apple',
          artist: 'Artist',
          durationMs: 180000,
          genre: 'Pop',
        ),
        AudioTrack(
          id: '3',
          path: '/music/song3.mp3',
          title: 'Mango',
          artist: 'Artist',
          durationMs: 180000,
          genre: 'Pop',
        ),
      ];

      final index = buildGenreIndex(tracks, includeUnknown: false);

      expect(index['Pop']![0].title, 'Apple');
      expect(index['Pop']![1].title, 'Mango');
      expect(index['Pop']![2].title, 'Zebra');
    });

    test('buildGenreIndex normalizes genre aliases', () {
      final tracks = [
        AudioTrack(
          id: '1',
          path: '/music/song1.mp3',
          title: 'Song 1',
          artist: 'Artist',
          durationMs: 180000,
          genre: 'hiphop',
        ),
        AudioTrack(
          id: '2',
          path: '/music/song2.mp3',
          title: 'Song 2',
          artist: 'Artist',
          durationMs: 180000,
          genre: 'Hip-Hop',
        ),
      ];

      final index = buildGenreIndex(tracks, includeUnknown: false);

      expect(index.keys, contains('Hip Hop'));
      expect(index.keys, isNot(contains('hiphop')));
      expect(index.keys, isNot(contains('Hip-Hop')));
      expect(index['Hip Hop']!.length, 2);
    });
  });
}

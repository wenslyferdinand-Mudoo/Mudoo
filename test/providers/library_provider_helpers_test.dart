import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/providers/library_provider.dart';

void main() {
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
  });
}

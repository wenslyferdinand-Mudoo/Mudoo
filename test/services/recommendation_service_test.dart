import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_model.dart';
import 'package:mudoo/services/recommendation_service_final.dart';

void main() {
  group('RecommendationService Tests', () {
    late RecommendationService service;

    final song1 = Song(
      id: '1',
      title: 'Rock Anthem',
      artist: 'Band A',
      album: 'Album X',
      albumArt: '',
      duration: 180000,
      filePath: '/rock1.mp3',
      genre: 'Rock',
      playCount: 10,
      addedDate: DateTime.now(),
      lastPlayed: DateTime.now(),
    );

    final song2 = Song(
      id: '2',
      title: 'Metal Power',
      artist: 'Band B',
      album: 'Album Y',
      albumArt: '',
      duration: 200000,
      filePath: '/metal1.mp3',
      genre: 'Metal', // similar to rock
      playCount: 5,
      addedDate: DateTime.now(),
      lastPlayed: DateTime.now(),
    );

    final song3 = Song(
      id: '3',
      title: 'Pop Beat',
      artist: 'Band C',
      album: 'Album Z',
      albumArt: '',
      duration: 150000,
      filePath: '/pop1.mp3',
      genre: 'Pop',
      playCount: 100, // Very popular
      addedDate: DateTime.now(),
      lastPlayed: DateTime.now(),
    );

    final song4 = Song(
      id: '4',
      title: 'Another Rock Song',
      artist: 'Band A', // Same artist as song1
      album: 'Album X',
      albumArt: '',
      duration: 190000,
      filePath: '/rock2.mp3',
      genre: 'Rock',
      playCount: 2,
      addedDate: DateTime.now(),
      lastPlayed: DateTime.now(),
    );

    setUp(() {
      service = RecommendationService();
      service.initialize([song1, song2, song3, song4]);
    });

    test('getRecommendations should prioritize same artist/genre and similar genres', () {
      final recs = service.getRecommendations(song1, maxResults: 2);

      expect(recs, isNotEmpty);
      // Same artist (Band A) / genre should be at the top
      expect(recs[0].id, equals('4'));
      // Metal (similar genre) or Pop should be next
      expect(recs[1].genre == 'Metal' || recs[1].genre == 'Pop', isTrue);
    });

    test('O(N) Performance Benchmark with large library', () {
      // Build a database of 1000 songs
      final largeDb = List.generate(1000, (i) {
        final genres = ['Rock', 'Metal', 'Pop', 'Electronic', 'Jazz', 'Classical', 'Country', 'Reggae'];
        return Song(
          id: 'song_$i',
          title: 'Title $i',
          artist: 'Artist ${i % 50}',
          album: 'Album ${i % 25}',
          albumArt: '',
          duration: 150000 + (i * 100) % 60000,
          filePath: '/path/to/$i.mp3',
          genre: genres[i % genres.length],
          playCount: i % 100,
          addedDate: DateTime.now(),
          lastPlayed: DateTime.now(),
        );
      });

      service.initialize(largeDb);

      // Warm-up to trigger JIT compilation of hot paths
      service.getRecommendations(largeDb[0], maxResults: 10);

      final stopwatch = Stopwatch()..start();
      final recs = service.getRecommendations(largeDb[0], maxResults: 10);
      stopwatch.stop();

      expect(recs.length, equals(10));
      print('⚡ Bolt Optimization Benchmark: O(N) getRecommendations on 1,000 songs took ${stopwatch.elapsedMicroseconds} µs');

      // An O(N^2) search would take much longer due to 1000 * 1000 inner operations.
      // Confirm that the execution is extremely rapid (well under 150 milliseconds on any platform).
      expect(stopwatch.elapsedMilliseconds, lessThan(150));
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_model.dart';
import 'package:mudoo/services/recommendation_service_final.dart';

void main() {
  group('RecommendationService Tests', () {
    late RecommendationService recommendationService;
    late List<Song> mockDatabase;

    setUp(() {
      recommendationService = RecommendationService();

      // Build a mock database of 500 songs to run a representative workload
      final now = DateTime.now();
      mockDatabase = List.generate(500, (index) {
        final genres = ['rock', 'pop', 'electronic', 'hip-hop', 'jazz', 'classical', 'country', 'reggae'];
        final artists = ['Artist A', 'Artist B', 'Artist C', 'Artist D', 'Artist E'];

        return Song(
          id: 'song_$index',
          title: 'Title $index',
          artist: artists[index % artists.length],
          album: 'Album ${index ~/ 10}',
          albumArt: 'assets/images/album.jpg',
          duration: 180000 + (index * 100),
          filePath: '/music/song_$index.mp3',
          genre: genres[index % genres.length],
          year: 2000 + (index % 24),
          rating: 3.0 + (index % 3) * 1.0,
          playCount: (index * 7) % 150,
          isFavorite: index % 17 == 0,
          addedDate: now.subtract(Duration(days: index % 60)),
          lastPlayed: now.subtract(Duration(days: index % 30)),
        );
      });

      recommendationService.initialize(mockDatabase);
    });

    test('getRecommendations should return valid recommendations matching query criteria', () {
      final seedTrack = mockDatabase[0]; // genre: rock, artist: Artist A
      final recs = recommendationService.getRecommendations(seedTrack, maxResults: 5);

      expect(recs.length, equals(5));
      expect(recs.contains(seedTrack), isFalse); // Should ignore self
    });

    test('getRecommendations benchmark / performance measurement', () {
      final seedTrack = mockDatabase[0];

      final stopwatch = Stopwatch()..start();
      // Run multiple iterations to measure performance accurately
      for (int i = 0; i < 20; i++) {
        recommendationService.getRecommendations(seedTrack, maxResults: 10);
      }
      stopwatch.stop();

      // ignore: avoid_print
      print('⚡ RecommendationService benchmark: ${stopwatch.elapsedMilliseconds} ms for 20 recommendations on a 500 song database');
    });
  });
}

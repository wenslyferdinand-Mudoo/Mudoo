import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_model.dart';
import 'package:mudoo/services/recommendation_service_final.dart';

void main() {
  group('RecommendationService Optimization Tests', () {
    late RecommendationService service;
    late List<Song> songDatabase;

    setUp(() {
      service = RecommendationService();

      // Seed 50 mock songs
      songDatabase = List.generate(50, (index) {
        final id = index.toString();
        final genre = index % 4 == 0
            ? 'Pop'
            : index % 4 == 1
            ? 'Rock'
            : index % 4 == 2
            ? 'Electronic'
            : 'Jazz';
        final artist = 'Artist ${index % 5}';
        return Song(
          id: id,
          title: 'Song $id',
          artist: artist,
          album: 'Album ${index % 10}',
          albumArt: 'art_$id.jpg',
          duration: 180000 + (index * 1000),
          filePath: '/music/song_$id.mp3',
          genre: genre,
          year: 2020 + (index % 5),
          rating: 3.5 + (index % 15) / 10.0,
          playCount: (index * 10) % 150,
          isFavorite: index % 7 == 0,
          addedDate: DateTime.now().subtract(Duration(days: index)),
          lastPlayed: DateTime.now().subtract(Duration(hours: index)),
        );
      });

      service.initialize(songDatabase);
    });

    test(
      'getRecommendations should generate correct and valid recommendations',
      () {
        final seedSong = songDatabase.first;
        final recommendations = service.getRecommendations(
          seedSong,
          maxResults: 5,
        );

        expect(recommendations, isNotEmpty);
        expect(recommendations.length, lessThanOrEqualTo(5));
        expect(recommendations.any((song) => song.id == seedSong.id), isFalse);
      },
    );

    test('Benchmark and optimize: verifying O(N) performance on large dataset', () {
      // Create a database of 1000 songs to simulate user library scaling
      final largeSongDatabase = List.generate(1000, (index) {
        final id = index.toString();
        final genre = index % 5 == 0
            ? 'Pop'
            : index % 5 == 1
            ? 'Rock'
            : index % 5 == 2
            ? 'Electronic'
            : index % 5 == 3
            ? 'Jazz'
            : 'Classical';
        final artist = 'Artist ${index % 25}';
        return Song(
          id: id,
          title: 'Song $id',
          artist: artist,
          album: 'Album ${index % 50}',
          albumArt: 'art_$id.jpg',
          duration: 180000 + (index * 10),
          filePath: '/music/song_$id.mp3',
          genre: genre,
          year: 2010 + (index % 15),
          rating: 3.0 + (index % 20) / 10.0,
          playCount: index % 100,
          isFavorite: index % 11 == 0,
          addedDate: DateTime.now().subtract(Duration(days: index % 100)),
          lastPlayed: DateTime.now().subtract(Duration(hours: index % 100)),
        );
      });

      service.initialize(largeSongDatabase);

      final seedSong = largeSongDatabase.first;

      // Benchmark execution time of optimized getRecommendations
      final stopwatch = Stopwatch()..start();
      final recommendations = service.getRecommendations(
        seedSong,
        maxResults: 10,
      );
      stopwatch.stop();

      print(
        '⚡ Bolt: Recommendation generation for 1000 songs completed in ${stopwatch.elapsedMicroseconds} microseconds',
      );

      expect(recommendations.length, equals(10));
      // Ensure the query runs in a highly optimal timeframe (typically <10ms for 1000 songs on modern systems)
      expect(
        stopwatch.elapsedMilliseconds,
        lessThan(50),
        reason: 'Recommendation logic took too long',
      );
    });
  });
}

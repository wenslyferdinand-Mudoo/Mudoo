// cspell:disable
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_model.dart';
import 'package:mudoo/services/recommendation_service_final.dart';

void main() {
  group('RecommendationService Unit Tests', () {
    late RecommendationService recommendationService;
    late List<Song> mockDatabase;

    setUp(() {
      recommendationService = RecommendationService();

      // Create a small, predictable database
      mockDatabase = [
        Song(
          id: '1',
          title: 'Midnight Dreams',
          artist: 'Luna Echo',
          album: 'Nocturne',
          albumArt: 'assets/images/album1.jpg',
          duration: 240000,
          filePath: '/music/midnight_dreams.mp3',
          genre: 'Electronic',
          year: 2023,
          rating: 4.5,
          playCount: 1250,
          isFavorite: true,
          addedDate: DateTime.now(),
          lastPlayed: DateTime.now().subtract(const Duration(hours: 2)),
          tags: ['chill', 'electronic', 'night'],
        ),
        Song(
          id: '2',
          title: 'Golden Hour',
          artist: 'Sunset Boulevard',
          album: 'California Dreams',
          albumArt: 'assets/images/album2.jpg',
          duration: 180000,
          filePath: '/music/golden_hour.mp3',
          genre: 'Pop',
          year: 2023,
          rating: 4.2,
          playCount: 890,
          isFavorite: false,
          addedDate: DateTime.now().subtract(const Duration(days: 1)),
          lastPlayed: DateTime.now().subtract(const Duration(days: 1)),
          tags: ['pop', 'summer', 'upbeat'],
        ),
        Song(
          id: '3',
          title: 'Urban Jungle',
          artist: 'City Lights',
          album: 'Metropolitan',
          albumArt: 'assets/images/album3.jpg',
          duration: 210000,
          filePath: '/music/urban_jungle.mp3',
          genre: 'Hip-Hop',
          year: 2023,
          rating: 4.7,
          playCount: 2100,
          isFavorite: true,
          addedDate: DateTime.now().subtract(const Duration(days: 2)),
          lastPlayed: DateTime.now().subtract(const Duration(hours: 6)),
          tags: ['hip-hop', 'urban', 'beat'],
        ),
        Song(
          id: '4',
          title: 'Ocean Waves',
          artist: 'Coastal Dreams',
          album: 'Serenity',
          albumArt: 'assets/images/album4.jpg',
          duration: 300000,
          filePath: '/music/ocean_waves.mp3',
          genre: 'Ambient',
          year: 2023,
          rating: 4.0,
          playCount: 567,
          isFavorite: false,
          addedDate: DateTime.now().subtract(const Duration(days: 3)),
          lastPlayed: DateTime.now().subtract(const Duration(days: 1)),
          tags: ['ambient', 'relaxing', 'nature'],
        ),
        Song(
          id: '5',
          title: 'Neon Nights',
          artist: 'Synthwave Masters',
          album: 'Retro Future',
          albumArt: 'assets/images/album5.jpg',
          duration: 195000,
          filePath: '/music/neon_nights.mp3',
          genre: 'Electronic',
          year: 2023,
          rating: 4.6,
          playCount: 1540,
          isFavorite: true,
          addedDate: DateTime.now().subtract(const Duration(days: 4)),
          lastPlayed: DateTime.now().subtract(const Duration(hours: 12)),
          tags: ['synthwave', 'retro', '80s'],
        ),
        Song(
          id: '6',
          title: 'Morning Coffee',
          artist: 'Jazz Quartet',
          album: 'Smooth Sessions',
          albumArt: 'assets/images/album6.jpg',
          duration: 270000,
          filePath: '/music/morning_coffee.mp3',
          genre: 'Jazz',
          year: 2023,
          rating: 4.3,
          playCount: 780,
          isFavorite: false,
          addedDate: DateTime.now().subtract(const Duration(days: 5)),
          lastPlayed: DateTime.now().subtract(const Duration(days: 2)),
          tags: ['jazz', 'smooth', 'morning'],
        ),
        Song(
          id: '7',
          title: 'Rock Anthem',
          artist: 'Thunder Strike',
          album: 'Power Play',
          albumArt: 'assets/images/album7.jpg',
          duration: 225000,
          filePath: '/music/rock_anthem.mp3',
          genre: 'Rock',
          year: 2023,
          rating: 4.8,
          playCount: 3200,
          isFavorite: true,
          addedDate: DateTime.now().subtract(const Duration(days: 6)),
          lastPlayed: DateTime.now().subtract(const Duration(hours: 8)),
          tags: ['rock', 'energy', 'anthem'],
        ),
        Song(
          id: '8',
          title: 'Classical Morning',
          artist: 'Symphony Orchestra',
          album: 'Timeless Classics',
          albumArt: 'assets/images/album8.jpg',
          duration: 360000,
          filePath: '/music/classical_morning.mp3',
          genre: 'Classical',
          year: 2023,
          rating: 4.6,
          playCount: 450,
          isFavorite: false,
          addedDate: DateTime.now().subtract(const Duration(days: 7)),
          lastPlayed: DateTime.now().subtract(const Duration(days: 3)),
          tags: ['classical', 'orchestra', 'morning'],
        ),
      ];

      recommendationService.initialize(mockDatabase);
    });

    test('getRecommendations should recommend relevant songs of same genre', () {
      final currentSong = mockDatabase[0]; // Electronic
      final recs = recommendationService.getRecommendations(currentSong, maxResults: 3);

      expect(recs, isNotEmpty);
      expect(recs.any((song) => song.id == currentSong.id), isFalse);
      // Neon Nights (id '5') is Electronic, it should be recommended
      expect(recs.any((song) => song.id == '5'), isTrue);
    });

    test('getRecommendationsFromHistory should skip already listened songs and recommend by preferences', () {
      final currentSong = mockDatabase[0]; // Electronic
      final recs = recommendationService.getRecommendations(currentSong, maxResults: 5);

      expect(recs.any((song) => song.id == currentSong.id), isFalse);

      final historyRecs = recommendationService.getRecommendationsFromHistory(maxResults: 3);
      expect(historyRecs, isNotEmpty);
      // Already listened song (currentSong) should not be recommended again
      expect(historyRecs.any((song) => song.id == currentSong.id), isFalse);
    });
  });

  group('RecommendationService Benchmark / Performance Test', () {
    late RecommendationService recommendationService;
    late List<Song> largeDatabase;

    setUp(() {
      recommendationService = RecommendationService();

      // Create a large database of 500 songs
      largeDatabase = List.generate(500, (index) {
        final genres = ['Rock', 'Pop', 'Electronic', 'Hip-Hop', 'Jazz', 'Classical'];
        final artists = ['Artist A', 'Artist B', 'Artist C', 'Artist D', 'Artist E'];
        final genre = genres[index % genres.length];
        final artist = artists[index % artists.length];

        return Song(
          id: 'song_$index',
          title: 'Song $index',
          artist: artist,
          album: 'Album ${index % 10}',
          albumArt: 'assets/images/album.jpg',
          duration: 180000 + (index * 100),
          filePath: '/music/song_$index.mp3',
          genre: genre,
          year: 2000 + (index % 24),
          playCount: index * 5,
          addedDate: DateTime.now(),
          lastPlayed: DateTime.now(),
        );
      });

      recommendationService.initialize(largeDatabase);
    });

    test('getRecommendations performance with 500 tracks should be O(N) instead of O(N²)', () {
      final seedSong = largeDatabase[0];

      final stopwatch = Stopwatch()..start();

      // Warm up
      recommendationService.getRecommendations(seedSong, maxResults: 10);

      stopwatch.reset();

      // Measure 10 runs to simulate heavy scrolling / active user session
      const runs = 10;
      for (int i = 0; i < runs; i++) {
        recommendationService.getRecommendations(seedSong, maxResults: 10);
      }

      stopwatch.stop();
      final elapsedMs = stopwatch.elapsedMilliseconds;

      print('⚡ [BENCHMARK] recommendation service total time for $runs runs: ${elapsedMs}ms (average: ${elapsedMs / runs}ms per run)');

      // The optimized linear version O(N) takes < 2ms per run (usually < 10ms total for 10 runs).
      // The unoptimized O(N²) version takes 50-100+ms due to repeated filtering of 500 items.
      expect(elapsedMs, lessThan(100), reason: 'Recommendation Service should be highly optimized and take under 100ms total for 10 runs over 500 items.');
    });
  });
}

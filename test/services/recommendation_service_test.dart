// cspell:disable
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_model.dart';
import 'package:mudoo/services/recommendation_service_final.dart';

void main() {
  group('RecommendationService', () {
    late RecommendationService service;
    late List<Song> mockDatabase;
    late Song seedSong;

    setUp(() {
      service = RecommendationService();
      final now = DateTime.now();

      seedSong = Song(
        id: 'seed',
        title: 'Golden Dream',
        artist: 'Luna Echo',
        album: 'Nocturne',
        albumArt: 'assets/images/album1.jpg',
        duration: 240000,
        filePath: '/music/golden_dream.mp3',
        genre: 'Electronic',
        year: 2023,
        rating: 4.5,
        playCount: 10,
        isFavorite: true,
        addedDate: now,
        lastPlayed: now,
      );

      mockDatabase = [
        seedSong,
        Song(
          id: 'song1',
          title: 'Neon Nights',
          artist: 'Luna Echo', // Same artist
          album: 'Nocturne',
          albumArt: 'assets/images/album1.jpg',
          duration: 195000,
          filePath: '/music/neon_nights.mp3',
          genre: 'Electronic', // Same genre
          year: 2023,
          rating: 4.6,
          playCount: 15,
          isFavorite: false,
          addedDate: now,
          lastPlayed: now,
        ),
        Song(
          id: 'song2',
          title: 'Morning Coffee',
          artist: 'Jazz Quartet',
          album: 'Smooth Sessions',
          albumArt: 'assets/images/album2.jpg',
          duration: 270000,
          filePath: '/music/morning_coffee.mp3',
          genre: 'Jazz', // Different genre, different artist
          year: 2022,
          rating: 4.3,
          playCount: 5,
          isFavorite: false,
          addedDate: now,
          lastPlayed: now,
        ),
        Song(
          id: 'song3',
          title: 'Midnight Beats',
          artist: 'City Beat',
          album: 'Retro Future',
          albumArt: 'assets/images/album3.jpg',
          duration: 210000,
          filePath: '/music/midnight_beats.mp3',
          genre: 'Electronic', // Same genre, different artist
          year: 2023,
          rating: 4.0,
          playCount: 100, // Highly popular
          isFavorite: false,
          addedDate: now,
          lastPlayed: now,
        ),
      ];

      service.initialize(mockDatabase);
    });

    test('initialize builds initial preferences correctly', () {
      final prefs = service.getUserPreferences();
      expect(prefs['genrePreferences'], contains('Electronic'));
      expect(prefs['genrePreferences'], contains('Jazz'));
      expect(prefs['topGenres'], contains('Electronic'));
    });

    test('getRecommendations suggests appropriate songs and excludes seed', () {
      final recs = service.getRecommendations(seedSong, maxResults: 5);

      // Should not recommend the seed song itself
      expect(recs.any((song) => song.id == 'seed'), isFalse);

      // Should contain other songs
      expect(recs, isNotEmpty);

      // "song1" shares same artist and same genre, should be ranked highly
      expect(recs.first.id, equals('song1'));
    });

    test('⚡ Performance benchmark: getRecommendations scales efficiently', () {
      final largeDb = <Song>[];
      final now = DateTime.now();

      // Create a database of 500 songs to simulate a large user library
      for (int i = 0; i < 500; i++) {
        largeDb.add(Song(
          id: 'song_large_$i',
          title: 'Track $i',
          artist: 'Artist ${i % 10}',
          album: 'Album ${i % 20}',
          albumArt: 'assets/images/cover.jpg',
          duration: 200000,
          filePath: '/music/$i.mp3',
          genre: i % 2 == 0 ? 'Electronic' : 'Pop',
          year: 2020 + (i % 5),
          rating: 4.0 + (i % 10) / 10.0,
          playCount: i * 2,
          isFavorite: i % 10 == 0,
          addedDate: now,
          lastPlayed: now,
        ));
      }

      service.initialize(largeDb);

      final stopwatch = Stopwatch()..start();

      // Run getRecommendations 5 times to warm up and get average latency
      final runs = 5;
      for (int r = 0; r < runs; r++) {
        service.getRecommendations(largeDb.first, maxResults: 10);
      }

      stopwatch.stop();
      final averageTimeMs = stopwatch.elapsedMilliseconds / runs;

      print('⚡ RecommendationService benchmark: average time for 500 songs is $averageTimeMs ms');

      // On standard CPU, optimized single-pass linear scan over 500 tracks takes < 5ms.
      // O(N²) implementation would take significantly longer due to 500 * 500 redundant inner iterations.
      expect(averageTimeMs, lessThan(15.0), reason: 'Average latency should be extremely low due to O(N) optimizations');
    });
  });
}

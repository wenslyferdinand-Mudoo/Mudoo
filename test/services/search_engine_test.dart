import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/models/playlist_model.dart';
import 'package:mudoo/services/search_engine.dart';

void main() {
  group('SearchEngine Optimization Tests', () {
    final now = DateTime.now();
    final tracks = List.generate(
      100,
      (i) => AudioTrack(
        id: 'track_$i',
        path: '/storage/music/song_$i.mp3',
        title: 'Song Title $i',
        artist: 'Artist ${i % 5}',
        album: 'Album ${i % 10}',
        genre: 'Genre ${i % 3}',
        durationMs: 180000,
      ),
    );

    final playlists = [
      Playlist(
        id: 'p1',
        name: 'My Favorites',
        createdAt: now,
        updatedAt: now,
        tracks: [],
      ),
      Playlist(
        id: 'p2',
        name: 'Rock Hits',
        createdAt: now,
        updatedAt: now,
        tracks: [],
      ),
    ];

    test('search returns correct results for songs', () {
      final engine = SearchEngine();
      final results =
          engine.search('Song Title 5', tracks: tracks, playlists: []);

      expect(results.songs.any((t) => t.title == 'Song Title 5'), isTrue);
      expect(results.songs.length, lessThanOrEqualTo(10));
    });

    test('search returns correct results for artists', () {
      final engine = SearchEngine();
      final results = engine.search('Artist 2', tracks: tracks, playlists: []);

      expect(results.artists.contains('Artist 2'), isTrue);
    });

    test('search returns correct results for genres', () {
      final engine = SearchEngine();
      final results = engine.search('Genre 1', tracks: tracks, playlists: []);

      expect(results.genres.contains('Genre 1'), isTrue);
    });

    test('search handles early exit correctly', () {
      // Create a large library where many items match
      final largeLibrary = List.generate(
        1000,
        (i) => AudioTrack(
          id: 'track_$i',
          path: '/storage/music/song_$i.mp3',
          title: 'Pop Song $i',
          artist: 'Pop Artist $i',
          album: 'Pop Album $i',
          genre: 'Pop',
          durationMs: 180000,
        ),
      );

      final engine = SearchEngine();
      final results = engine.search('Pop', tracks: largeLibrary, playlists: []);

      expect(results.songs.length, equals(10));
      expect(results.artists.length, equals(10));
      expect(results.albums.length, equals(10));
      expect(results.genres.length, equals(1)); // Only one unique genre 'Pop'
    });

    test('dynamicSuggestions returns top items', () {
      final engine = SearchEngine();
      final suggestions = engine.dynamicSuggestions(tracks);

      expect(suggestions.length, lessThanOrEqualTo(8));
      // With our setup, Genre 0, 1, 2 should be there
      expect(suggestions.contains('Genre 0'), isTrue);
      expect(suggestions.contains('Artist 0'), isTrue);
    });

    test('playlists are searched correctly', () {
      final engine = SearchEngine();
      final results = engine.search('Rock', tracks: [], playlists: playlists);

      expect(results.playlists.length, equals(1));
      expect(results.playlists.first.name, equals('Rock Hits'));
    });
  });
}

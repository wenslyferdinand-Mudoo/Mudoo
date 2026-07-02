import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/services/search_engine.dart';

void main() {
  group('SearchEngine Bolt Optimizations', () {
    late SearchEngine searchEngine;
    late List<AudioTrack> mockTracks;

    setUp(() {
      searchEngine = SearchEngine.instance;
      mockTracks = [
        AudioTrack(
          id: '1',
          path: '/music/rock1.mp3',
          title: 'Rock Anthem',
          artist: 'Stone Cold',
          album: 'Hard Place',
          genre: 'Rock',
          durationMs: 200000,
        ),
        AudioTrack(
          id: '2',
          path: '/music/pop1.mp3',
          title: 'Pop Star',
          artist: 'Sunny G',
          album: 'Summer Days',
          genre: 'Pop',
          durationMs: 180000,
        ),
        AudioTrack(
          id: '3',
          path: '/music/rock2.mp3',
          title: 'Deep Stone',
          artist: 'Stone Cold',
          album: 'Hard Place',
          genre: 'Rock',
          durationMs: 220000,
        ),
        // Adding more tracks to test limits if needed, but 3 is enough for basic verification
      ];
    });

    test('search matches genres in track search (via searchString)', () {
      final results = searchEngine.search('Pop', tracks: mockTracks, playlists: []);

      expect(results.songs.length, 1);
      expect(results.songs.first.title, 'Pop Star');
      expect(results.genres, contains('Pop'));
    });

    test('search matches artists correctly', () {
      final results = searchEngine.search('Stone', tracks: mockTracks, playlists: []);

      expect(results.songs.length, 2);
      expect(results.artists, contains('Stone Cold'));
      expect(results.artists.length, 1); // Unique
    });

    test('search matches albums correctly', () {
      final results = searchEngine.search('Hard', tracks: mockTracks, playlists: []);

      expect(results.songs.length, 2);
      expect(results.albums, contains('Hard Place'));
    });

    test('dynamicSuggestions returns unique top items', () {
      final suggestions = searchEngine.dynamicSuggestions(mockTracks);

      expect(suggestions, contains('Rock'));
      expect(suggestions, contains('Pop'));
      expect(suggestions, contains('Stone Cold'));
      expect(suggestions, contains('Sunny G'));
      expect(suggestions.length, lessThanOrEqualTo(8));
    });

    test('search respects _sectionLimit', () {
      // Create 15 identical tracks (except ID)
      final manyTracks = List.generate(15, (i) => AudioTrack(
        id: 'id_$i',
        path: '/music/song_$i.mp3',
        title: 'Song matching query',
        artist: 'Artist matching query',
        album: 'Album matching query',
        genre: 'Genre matching query',
        durationMs: 1000,
      ));

      final results = searchEngine.search('matching', tracks: manyTracks, playlists: []);

      expect(results.songs.length, 10);
      expect(results.artists.length, 1); // Unique
      expect(results.albums.length, 1); // Unique
      expect(results.genres.length, 1); // Unique
    });
  });
}

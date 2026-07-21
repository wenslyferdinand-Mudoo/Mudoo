
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/services/search_engine.dart';
import 'package:mudoo/models/playlist_model.dart';

void main() {
  group('SearchEngine', () {
    final searchEngine = SearchEngine();
    final tracks = [
      AudioTrack(id: '1', path: 'p1', title: 'Song One', artist: 'Artist A', album: 'Album X', genre: 'Rock', durationMs: 100),
      AudioTrack(id: '2', path: 'p2', title: 'Song Two', artist: 'Artist B', album: 'Album Y', genre: 'Pop', durationMs: 200),
      AudioTrack(id: '3', path: 'p3', title: 'Another Song', artist: 'Artist A', album: 'Album Z', genre: 'Rock', durationMs: 300),
    ];

    test('search should return correct results for songs', () {
      final results = searchEngine.search('Song', tracks: tracks, playlists: []);
      expect(results.songs.length, equals(3));
    });

    test('search should return correct results for artists', () {
      final results = searchEngine.search('Artist A', tracks: tracks, playlists: []);
      expect(results.artists, contains('Artist A'));
      expect(results.artists.length, equals(1));
    });

    test('search should return correct results for genres', () {
      final results = searchEngine.search('Rock', tracks: tracks, playlists: []);
      expect(results.genres, contains('Rock'));
    });

    test('dynamicSuggestions should return top genres and artists', () {
      final suggestions = searchEngine.dynamicSuggestions(tracks);
      expect(suggestions, contains('Rock'));
      expect(suggestions, contains('Artist A'));
    });

    test('search should not crash on special characters', () {
      final results = searchEngine.search(r'*"\`[]{}()\\^$|?+.', tracks: tracks, playlists: []);
      expect(results, isNotNull);
      expect(results.songs, isEmpty);
    });
  });
}

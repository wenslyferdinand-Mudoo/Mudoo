import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/models/playlist_model.dart';
import 'package:mudoo/services/search_engine.dart';

void main() {
  group('SearchEngine Optimization & Correctness', () {
    final tracks = [
      AudioTrack(
        id: '1',
        path: 'music/song1.mp3',
        title: 'Bohemian Rhapsody',
        artist: 'Queen',
        album: 'A Night at the Opera',
        genre: 'Rock',
        durationMs: 354000,
      ),
      AudioTrack(
        id: '2',
        path: 'music/song2.mp3',
        title: 'Another One Bites the Dust',
        artist: 'Queen',
        album: 'The Game',
        genre: 'Rock',
        durationMs: 215000,
      ),
      AudioTrack(
        id: '3',
        path: 'music/song3.mp3',
        title: 'Billie Jean',
        artist: 'Michael Jackson',
        album: 'Thriller',
        genre: 'Pop',
        durationMs: 294000,
      ),
      AudioTrack(
        id: '4',
        path: 'music/song4.mp3',
        title: 'Beat It',
        artist: 'Michael Jackson',
        album: 'Thriller',
        genre: 'Pop',
        durationMs: 258000,
      ),
    ];

    test('Search finds songs by title', () {
      final results = SearchEngine.instance.search('Bohemian', tracks: tracks, playlists: []);
      expect(results.songs.length, 1);
      expect(results.songs.first.title, 'Bohemian Rhapsody');
    });

    test('Search finds artists', () {
      final results = SearchEngine.instance.search('Queen', tracks: tracks, playlists: []);
      expect(results.artists.length, 1);
      expect(results.artists.first, 'Queen');
      // Should also find songs by that artist
      expect(results.songs.any((s) => s.artist == 'Queen'), true);
    });

    test('Search finds albums', () {
      final results = SearchEngine.instance.search('Thriller', tracks: tracks, playlists: []);
      expect(results.albums.length, 1);
      expect(results.albums.first, 'Thriller');
    });

    test('Search finds genres (now included in searchString)', () {
      final results = SearchEngine.instance.search('Rock', tracks: tracks, playlists: []);
      expect(results.genres.length, 1);
      expect(results.genres.first, 'Rock');
      // Songs should also match because genre is in searchString
      expect(results.songs.any((s) => s.genre == 'Rock'), true);
    });

    test('Search is case-insensitive', () {
      final results = SearchEngine.instance.search('queen', tracks: tracks, playlists: []);
      expect(results.artists.length, 1);
      expect(results.artists.first, 'Queen');
    });

    test('Dynamic suggestions count genres and artists correctly', () {
      final suggestions = SearchEngine.instance.dynamicSuggestions(tracks);
      // Top genres: Pop (2), Rock (2)
      // Top artists: Queen (2), Michael Jackson (2)
      expect(suggestions.contains('Pop'), true);
      expect(suggestions.contains('Rock'), true);
      expect(suggestions.contains('Queen'), true);
      expect(suggestions.contains('Michael Jackson'), true);
    });

    test('Search handles empty results gracefully', () {
      final results = SearchEngine.instance.search('NonExistent', tracks: tracks, playlists: []);
      expect(results.songs.isEmpty, true);
      expect(results.artists.isEmpty, true);
      expect(results.albums.isEmpty, true);
      expect(results.genres.isEmpty, true);
    });
  });
}

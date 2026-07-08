import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/models/playlist_model.dart';
import 'package:mudoo/services/search_engine.dart';

void main() {
  group('SearchEngine', () {
    final tracks = [
      AudioTrack(
        id: '1',
        path: 'path/to/song1.mp3',
        title: 'Calm Down',
        artist: 'Rema',
        album: 'Rave & Roses',
        genre: 'Afrobeat',
        durationMs: 200000,
      ),
      AudioTrack(
        id: '2',
        path: 'path/to/song2.mp3',
        title: 'Love Nwantiti',
        artist: 'CKay',
        album: 'CKay The First',
        genre: 'Afropop',
        durationMs: 180000,
      ),
      AudioTrack(
        id: '3',
        path: 'path/to/song3.mp3',
        title: 'Last Last',
        artist: 'Burna Boy',
        album: 'Love, Damini',
        genre: 'Afrobeat',
        durationMs: 170000,
      ),
    ];

    final playlists = [
      Playlist(
        id: 'p1',
        name: 'Chill Vibes',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    ];

    test('search returns matching songs', () {
      final engine = SearchEngine();
      final results = engine.search('Calm', tracks: tracks, playlists: playlists);

      expect(results.songs.length, 1);
      expect(results.songs.first.title, 'Calm Down');
    });

    test('search returns matching artists', () {
      final engine = SearchEngine();
      final results = engine.search('Burna', tracks: tracks, playlists: playlists);

      expect(results.artists.length, 1);
      expect(results.artists.first, 'Burna Boy');
    });

    test('search returns matching genres', () {
      final engine = SearchEngine();
      final results = engine.search('Afropop', tracks: tracks, playlists: playlists);

      expect(results.genres.length, 1);
      expect(results.genres.first, 'Afropop');
    });

    test('dynamicSuggestions returns top genres and artists', () {
      final engine = SearchEngine();
      final suggestions = engine.dynamicSuggestions(tracks);

      expect(suggestions, contains('Afrobeat'));
      expect(suggestions, contains('Rema'));
      expect(suggestions, contains('CKay'));
      expect(suggestions, contains('Burna Boy'));
    });
  });
}

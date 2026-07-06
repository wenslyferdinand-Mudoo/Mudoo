import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/models/playlist_model.dart';
import 'package:mudoo/services/search_engine.dart';

void main() {
  group('SearchEngine Tests', () {
    final now = DateTime.now();
    final tracks = [
      AudioTrack(
        id: '1',
        path: '/music/song1.mp3',
        title: 'Bohemian Rhapsody',
        artist: 'Queen',
        album: 'A Night at the Opera',
        genre: 'Rock',
        durationMs: 354000,
      ),
      AudioTrack(
        id: '2',
        path: '/music/song2.mp3',
        title: 'Another One Bites the Dust',
        artist: 'Queen',
        album: 'The Game',
        genre: 'Rock',
        durationMs: 213000,
      ),
      AudioTrack(
        id: '3',
        path: '/music/song3.mp3',
        title: 'Thriller',
        artist: 'Michael Jackson',
        album: 'Thriller',
        genre: 'Pop',
        durationMs: 357000,
      ),
      AudioTrack(
        id: '4',
        path: '/music/song4.mp3',
        title: 'Billie Jean',
        artist: 'Michael Jackson',
        album: 'Thriller',
        genre: 'Pop',
        durationMs: 294000,
      ),
      AudioTrack(
        id: '5',
        path: '/music/song5.mp3',
        title: 'Hotel California',
        artist: 'Eagles',
        album: 'Hotel California',
        genre: 'Rock',
        durationMs: 391000,
      ),
    ];

    final playlists = [
      Playlist(
        id: 'p1',
        name: 'Rock Classics',
        tracks: [tracks[0], tracks[1], tracks[4]],
        createdAt: now,
        updatedAt: now,
        trackCount: 3,
      ),
      Playlist(
        id: 'p2',
        name: 'Pop Hits',
        tracks: [tracks[2], tracks[3]],
        createdAt: now,
        updatedAt: now,
        trackCount: 2,
      ),
    ];

    final searchEngine = SearchEngine();

    test('search by title', () {
      final results = searchEngine.search('Bohemian', tracks: tracks, playlists: playlists);
      expect(results.songs.length, 1);
      expect(results.songs[0].title, 'Bohemian Rhapsody');
    });

    test('search by artist', () {
      final results = searchEngine.search('Queen', tracks: tracks, playlists: playlists);
      expect(results.songs.length, 2);
      expect(results.artists.length, 1);
      expect(results.artists[0], 'Queen');
    });

    test('search by album', () {
      final results = searchEngine.search('Thriller', tracks: tracks, playlists: playlists);
      expect(results.songs.length, 2); // Both Thriller and Billie Jean are in Thriller album
      expect(results.albums.length, 1);
      expect(results.albums[0], 'Thriller');
    });

    test('search by genre', () {
      final results = searchEngine.search('Rock', tracks: tracks, playlists: playlists);
      expect(results.songs.length, 3);
      expect(results.genres.length, 1);
      expect(results.genres[0], 'Rock');
    });

    test('search by playlist name', () {
      final results = searchEngine.search('Classic', tracks: tracks, playlists: playlists);
      expect(results.playlists.length, 1);
      expect(results.playlists[0].name, 'Rock Classics');
    });

    test('dynamicSuggestions returns top genres and artists', () {
      final suggestions = searchEngine.dynamicSuggestions(tracks);
      // Rock (3), Pop (2)
      // Queen (2), Michael Jackson (2), Eagles (1)
      expect(suggestions, contains('Rock'));
      expect(suggestions, contains('Pop'));
      expect(suggestions, contains('Queen'));
      expect(suggestions, contains('Michael Jackson'));
    });
  });
}

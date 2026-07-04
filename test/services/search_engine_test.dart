import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/models/playlist_model.dart';
import 'package:mudoo/services/search_engine.dart';

void main() {
  group('SearchEngine Optimization Tests', () {
    final searchEngine = SearchEngine();

    final tracks = [
      AudioTrack(
        id: '1',
        path: 'path/to/song1.mp3',
        title: 'Calm Waters',
        artist: 'Nature Boy',
        album: 'Serenity',
        genre: 'Ambient',
        durationMs: 120000,
      ),
      AudioTrack(
        id: '2',
        path: 'path/to/song2.mp3',
        title: 'Stormy Night',
        artist: 'Nature Boy',
        album: 'Chaos',
        genre: 'Ambient',
        durationMs: 150000,
      ),
      AudioTrack(
        id: '3',
        path: 'path/to/song3.mp3',
        title: 'Rock On',
        artist: 'The Rockers',
        album: 'Loud',
        genre: 'Rock',
        durationMs: 180000,
      ),
      AudioTrack(
        id: '4',
        path: 'path/to/song4.mp3',
        title: 'Jazz Vibes',
        artist: 'Smooth Operator',
        album: 'Chill',
        genre: 'Jazz',
        durationMs: 200000,
      ),
    ];

    final playlists = [
      Playlist(
        id: 'p1',
        name: 'Ambient Focus',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        tracks: [tracks[0], tracks[1]],
      ),
      Playlist(
        id: 'p2',
        name: 'Rock Party',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        tracks: [tracks[2]],
      ),
    ];

    test('search returns correct results using pre-computed searchString', () {
      final results = searchEngine.search('Nature', tracks: tracks, playlists: playlists);

      expect(results.songs.length, 2);
      expect(results.artists.length, 1);
      expect(results.artists.first, 'Nature Boy');
    });

    test('search handles genre matching (now included in searchString)', () {
      final results = searchEngine.search('Rock', tracks: tracks, playlists: playlists);

      // Should match "Rock On" (title) and "Rock" (genre)
      expect(results.songs.any((s) => s.title == 'Rock On'), true);
      expect(results.genres.contains('Rock'), true);
      expect(results.playlists.any((p) => p.name == 'Rock Party'), true);
    });

    test('dynamicSuggestions performs single-pass correctly', () {
      final suggestions = searchEngine.dynamicSuggestions(tracks);

      // Top genres: Ambient (2), Rock (1), Jazz (1)
      // Top artists: Nature Boy (2), The Rockers (1), Smooth Operator (1)
      expect(suggestions.contains('Ambient'), true);
      expect(suggestions.contains('Nature Boy'), true);
      expect(suggestions.length, 6); // Ambient, Rock, Jazz, Nature Boy, The Rockers, Smooth Operator
    });

    test('search respects section limit and early exit', () {
      // Create 20 tracks with same artist to test limit
      final manyTracks = List.generate(20, (i) => AudioTrack(
        id: 'id_$i',
        path: 'path/song$i.mp3',
        title: 'Title $i',
        artist: 'Artist X',
        album: 'Album $i',
        genre: 'Genre $i',
        durationMs: 1000,
      ));

      final results = searchEngine.search('Artist X', tracks: manyTracks, playlists: []);

      expect(results.songs.length, 10); // _sectionLimit is 10
      expect(results.artists.length, 1);
      expect(results.artists.first, 'Artist X');
    });
  });
}

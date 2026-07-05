import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/models/playlist_model.dart';
import 'package:mudoo/services/search_engine.dart';

void main() {
  group('SearchEngine Optimization Tests', () {
    final tracks = [
      AudioTrack(
        id: '1',
        path: '/music/song1.mp3',
        title: 'Deep Love',
        artist: 'John Doe',
        album: 'Acoustic Soul',
        genre: 'Soul',
        durationMs: 180000,
      ),
      AudioTrack(
        id: '2',
        path: '/music/song2.mp3',
        title: 'Summer Vibes',
        artist: 'Jane Smith',
        album: 'Chill Out',
        genre: 'Pop',
        durationMs: 210000,
      ),
      AudioTrack(
        id: '3',
        path: '/music/song3.mp3',
        title: 'Mountain High',
        artist: 'John Doe',
        album: 'Nature',
        genre: 'Folk',
        durationMs: 240000,
      ),
    ];

    final now = DateTime.now();
    final playlists = [
      Playlist(
        id: 'p1',
        name: 'Chill Hits',
        tracks: [tracks[1]],
        createdAt: now,
        updatedAt: now,
        trackCount: 1,
      ),
    ];

    test('search returns matching songs across different fields', () {
      final engine = SearchEngine();

      // Search by title
      final result1 = engine.search('Deep', tracks: tracks, playlists: playlists);
      expect(result1.songs.length, 1);
      expect(result1.songs.first.title, 'Deep Love');

      // Search by artist
      final result2 = engine.search('John', tracks: tracks, playlists: playlists);
      expect(result2.songs.length, 2);
      expect(result2.artists, contains('John Doe'));

      // Search by genre (now included in searchString)
      final result3 = engine.search('Soul', tracks: tracks, playlists: playlists);
      expect(result3.songs.length, 1);
      expect(result3.genres, contains('Soul'));
    });

    test('search handles empty or whitespace queries', () {
      final engine = SearchEngine();
      final result = engine.search('   ', tracks: tracks, playlists: playlists);
      expect(result.isEmpty, isTrue);
    });

    test('dynamicSuggestions collects top genres and artists in single pass', () {
      final engine = SearchEngine();
      final suggestions = engine.dynamicSuggestions(tracks);

      expect(suggestions, contains('John Doe')); // Most frequent artist
      expect(suggestions, contains('Soul'));
      expect(suggestions, contains('Pop'));
      expect(suggestions, contains('Folk'));
      expect(suggestions.length, isPositive);
    });

    test('search honors section limits', () {
      final engine = SearchEngine();
      // Create 15 tracks with same artist
      final manyTracks = List.generate(15, (i) => AudioTrack(
        id: 'id_$i',
        path: '/path/$i.mp3',
        title: 'Song $i',
        artist: 'Repeat Artist',
        durationMs: 100,
      ));

      final result = engine.search('Repeat', tracks: manyTracks, playlists: []);
      expect(result.songs.length, 10); // _sectionLimit is 10
      expect(result.artists.length, 1);
    });
  });
}

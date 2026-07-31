// cspell:disable
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/core/services/recommendation_engine.dart';

class FakeMudooDatabase extends Mock implements MudooDatabase {
  final List<Map<String, dynamic>> tracks = [];

  @override
  Future<Map<String, dynamic>?> getTrack(String id) async {
    try {
      return tracks.firstWhere((t) => t['id'] == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getAllTracks({
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    var result = List<Map<String, dynamic>>.from(tracks);
    if (limit != null) {
      result = result.take(limit).toList();
    }
    return result;
  }
}

void main() {
  group('RecommendationEngine (Optimized)', () {
    late RecommendationEngine engine;
    late FakeMudooDatabase fakeDb;

    setUp(() {
      engine = RecommendationEngine();
      fakeDb = FakeMudooDatabase();
      engine.setDatabaseForTesting(fakeDb);
    });

    test(
      'getSimilarTracks correctly calculates scores and returns similar tracks',
      () async {
        // Add tracks to fake database
        fakeDb.tracks.addAll([
          {
            'id': 'seed',
            'path': '/music/seed.mp3',
            'title': 'Seed Track',
            'artist': 'Artist A',
            'album': 'Album X',
            'genre': 'Rock',
            'play_count': 10,
            'skip_count': 1,
            'is_favorite': 1,
            'last_played': DateTime.now().millisecondsSinceEpoch,
          },
          {
            'id': 'track1', // Same genre & artist & album
            'path': '/music/track1.mp3',
            'title': 'Track One',
            'artist': 'Artist A',
            'album': 'Album X',
            'genre': 'Rock',
            'play_count': 5,
            'skip_count': 0,
            'is_favorite': 0,
            'last_played': DateTime.now().millisecondsSinceEpoch - 1000 * 60,
          },
          {
            'id': 'track2', // Same genre, different artist
            'path': '/music/track2.mp3',
            'title': 'Track Two',
            'artist': 'Artist B',
            'album': 'Album Y',
            'genre': 'Rock',
            'play_count': 2,
            'skip_count': 0,
            'is_favorite': 0,
            'last_played': null,
          },
          {
            'id': 'track3', // Different genre and artist
            'path': '/music/track3.mp3',
            'title': 'Track Three',
            'artist': 'Artist C',
            'album': 'Album Z',
            'genre': 'Jazz',
            'play_count': 0,
            'skip_count': 0,
            'is_favorite': 0,
            'last_played': null,
          },
        ]);

        final similar = await engine.getSimilarTracks('seed', limit: 2);

        // track1 should have highest similarity because of same genre, artist, and album.
        // track2 should be next (same genre).
        // track3 has no matches so it has lowest score.
        expect(similar, isNotEmpty);
        expect(similar.first, equals('track1'));
        expect(similar, contains('track2'));
        expect(similar, isNot(contains('seed')));
      },
    );

    test('getSimilarTracks returns empty list for non-existent seed', () async {
      final similar = await engine.getSimilarTracks('invalid_seed');
      expect(similar, isEmpty);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/core/services/recommendation_engine.dart';

class FakeMudooDatabase implements MudooDatabase {
  final List<Map<String, dynamic>> tracks;

  FakeMudooDatabase(this.tracks);

  @override
  Future<Map<String, dynamic>?> getTrack(String id) async {
    for (final track in tracks) {
      if (track['id'] == id) {
        return track;
      }
    }
    return null;
  }

  @override
  Future<List<Map<String, dynamic>>> getAllTracks({
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    if (limit != null) {
      return tracks.take(limit).toList();
    }
    return tracks;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('RecommendationEngine getSimilarTracks Optimization', () {
    late RecommendationEngine engine;

    setUp(() {
      engine = RecommendationEngine();
    });

    test('should recommend similar tracks correctly using in-memory direct listening score', () async {
      // Seed track is Rock, by Artist A, Album X
      final tracks = [
        {
          'id': 'seed',
          'title': 'Seed Song',
          'artist': 'Artist A',
          'album': 'Album X',
          'genre': 'Rock',
          'play_count': 10,
          'is_favorite': 1,
          'skip_count': 0,
          'last_played': DateTime.now().millisecondsSinceEpoch,
        },
        {
          'id': 'track_matching_all',
          'title': 'Best Match',
          'artist': 'Artist A',
          'album': 'Album X',
          'genre': 'Rock',
          'play_count': 20,
          'is_favorite': 1,
          'skip_count': 0,
          'last_played': DateTime.now().millisecondsSinceEpoch,
        },
        {
          'id': 'track_matching_genre',
          'title': 'Genre Match',
          'artist': 'Artist B',
          'album': 'Album Y',
          'genre': 'Rock',
          'play_count': 1,
          'is_favorite': 0,
          'skip_count': 0,
          'last_played': DateTime.now().millisecondsSinceEpoch,
        },
        {
          'id': 'track_matching_artist',
          'title': 'Artist Match',
          'artist': 'Artist A',
          'album': 'Album Z',
          'genre': 'Pop',
          'play_count': 2,
          'is_favorite': 0,
          'skip_count': 0,
          'last_played': DateTime.now().millisecondsSinceEpoch,
        },
        {
          'id': 'track_no_match',
          'title': 'No Match',
          'artist': 'Artist C',
          'album': 'Album W',
          'genre': 'Jazz',
          'play_count': 0,
          'is_favorite': 0,
          'skip_count': 5,
          'last_played': null,
        }
      ];

      final fakeDb = FakeMudooDatabase(tracks);
      engine.setDatabaseForTesting(fakeDb);

      final recommendations = await engine.getSimilarTracks('seed', limit: 5);

      // Verify recommendations structure
      expect(recommendations, isNotEmpty);
      expect(recommendations.contains('seed'), isFalse, reason: 'Should not recommend the seed track itself');

      // Best match should be first because it matches artist, genre, album and has high play count & favorite boost
      expect(recommendations.first, equals('track_matching_all'));

      // No match track has skipped history and no matching metadata, should be last or lower rank
      expect(recommendations.last, equals('track_no_match'));
    });
  });
}

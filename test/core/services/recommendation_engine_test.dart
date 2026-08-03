import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/core/services/recommendation_engine.dart';

class MockMudooDatabase extends MudooDatabase {
  MockMudooDatabase() : super.internal();

  final Map<String, Map<String, dynamic>> tracks = {};

  @override
  Future<Map<String, dynamic>?> getTrack(String id) async {
    return tracks[id];
  }

  @override
  Future<List<Map<String, dynamic>>> getAllTracks({
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    var list = tracks.values.toList();
    if (limit != null) {
      list = list.take(limit).toList();
    }
    return list;
  }
}

void main() {
  group('RecommendationEngine', () {
    late RecommendationEngine engine;
    late MockMudooDatabase mockDb;

    setUp(() {
      engine = RecommendationEngine();
      mockDb = MockMudooDatabase();
      engine.setDatabaseForTesting(mockDb);
    });

    test('getSimilarTracks returns correct ordered recommendations based on genre and artist', () async {
      // 1. Setup seed track and candidates in the mock DB
      mockDb.tracks['seed'] = {
        'id': 'seed',
        'title': 'Song Seed',
        'artist': 'Adele',
        'album': '21',
        'genre': 'Pop',
        'play_count': 5,
        'is_favorite': 1,
        'skip_count': 0,
        'last_played': DateTime.now().millisecondsSinceEpoch,
      };

      // Candidate 1: Same artist and genre and album (should have high score)
      mockDb.tracks['track1'] = {
        'id': 'track1',
        'title': 'Same Artist and Album',
        'artist': 'Adele',
        'album': '21',
        'genre': 'Pop',
        'play_count': 10,
        'is_favorite': 1,
        'skip_count': 0,
        'last_played': DateTime.now().millisecondsSinceEpoch,
      };

      // Candidate 2: Same genre only
      mockDb.tracks['track2'] = {
        'id': 'track2',
        'title': 'Same Genre Only',
        'artist': 'Other Artist',
        'album': 'Some Album',
        'genre': 'Pop',
        'play_count': 1,
        'is_favorite': 0,
        'skip_count': 0,
        'last_played': null,
      };

      // Candidate 3: Completely different
      mockDb.tracks['track3'] = {
        'id': 'track3',
        'title': 'Different Track',
        'artist': 'Rock Band',
        'album': 'Heavy Metal Album',
        'genre': 'Metal',
        'play_count': 0,
        'is_favorite': 0,
        'skip_count': 0,
        'last_played': null,
      };

      // 2. Get recommendations
      final recommendations = await engine.getSimilarTracks('seed', limit: 5);

      // 3. Assertions
      expect(recommendations, isNotEmpty);
      expect(recommendations.length, equals(3));

      // 'track1' has same artist, genre, album and high listening score -> should be ranked first
      expect(recommendations[0], equals('track1'));
      // 'track2' has same genre and some base score -> should be ranked second
      expect(recommendations[1], equals('track2'));
      // 'track3' has no genre, artist or album match -> should be ranked last
      expect(recommendations[2], equals('track3'));
    });

    test('getSimilarTracks returns empty list if seed track not found', () async {
      final recommendations = await engine.getSimilarTracks('non_existent');
      expect(recommendations, isEmpty);
    });
  });
}

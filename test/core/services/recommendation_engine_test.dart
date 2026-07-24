import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/core/services/recommendation_engine.dart';

class MockMudooDatabase implements MudooDatabase {
  final Map<String, Map<String, dynamic>> tracks = {};
  final List<Map<String, dynamic>> allTracksList = [];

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
    if (limit != null && allTracksList.length > limit) {
      return allTracksList.sublist(0, limit);
    }
    return allTracksList;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('RecommendationEngine', () {
    late RecommendationEngine engine;
    late MockMudooDatabase mockDb;

    setUp(() {
      engine = RecommendationEngine();
      mockDb = MockMudooDatabase();
      engine.databaseForTesting = mockDb;
    });

    test('getSimilarTracks returns empty if seed track not found', () async {
      final recs = await engine.getSimilarTracks('non-existent');
      expect(recs, isEmpty);
    });

    test('getSimilarTracks scores and sorts candidate tracks correctly', () async {
      // Setup seed track
      const seedId = 'seed_1';
      final seedTrack = {
        'id': seedId,
        'title': 'Song A',
        'artist': 'Artist A',
        'album': 'Album A',
        'genre': 'Rock',
        'play_count': 0,
        'is_favorite': 0,
        'skip_count': 0,
        'last_played': null,
      };
      mockDb.tracks[seedId] = seedTrack;

      // Candidate 1: Same genre (should score genre match)
      const cand1Id = 'cand_1';
      final cand1 = {
        'id': cand1Id,
        'title': 'Rock Song',
        'artist': 'Artist B',
        'album': 'Album B',
        'genre': 'Rock',
        'play_count': 0,
        'is_favorite': 0,
        'skip_count': 0,
        'last_played': null,
      };

      // Candidate 2: Same artist (should score artist match)
      const cand2Id = 'cand_2';
      final cand2 = {
        'id': cand2Id,
        'title': 'Another Adele Song',
        'artist': 'Artist A',
        'album': 'Album C',
        'genre': 'Pop',
        'play_count': 0,
        'is_favorite': 0,
        'skip_count': 0,
        'last_played': null,
      };

      // Candidate 3: Same genre + Same artist + Same album (should score very high)
      const cand3Id = 'cand_3';
      final cand3 = {
        'id': cand3Id,
        'title': 'Rock Masterpiece',
        'artist': 'Artist A',
        'album': 'Album A',
        'genre': 'Rock',
        'play_count': 0,
        'is_favorite': 0,
        'skip_count': 0,
        'last_played': null,
      };

      // Candidate 4: Completely different track
      const cand4Id = 'cand_4';
      final cand4 = {
        'id': cand4Id,
        'title': 'Jazz Song',
        'artist': 'Artist C',
        'album': 'Album D',
        'genre': 'Jazz',
        'play_count': 0,
        'is_favorite': 0,
        'skip_count': 0,
        'last_played': null,
      };

      // Add all to db list
      mockDb.allTracksList.addAll([seedTrack, cand1, cand2, cand3, cand4]);

      final recs = await engine.getSimilarTracks(seedId, limit: 10);

      // Verify that seed track itself is excluded from recommendations
      expect(recs.contains(seedId), isFalse);

      // Verify order of recommendations (cand3 should be first as it matches genre, artist, and album)
      expect(recs.length, 4);
      expect(recs[0], cand3Id); // Matches genre, artist, album
      expect(recs[3], cand4Id); // Matches nothing (lowest score)
    });

    test('getSimilarTracks correctly incorporates listening scores', () async {
      const seedId = 'seed_1';
      final seedTrack = {
        'id': seedId,
        'title': 'Song A',
        'artist': 'Artist A',
        'album': 'Album A',
        'genre': 'Rock',
        'play_count': 0,
        'is_favorite': 0,
        'skip_count': 0,
        'last_played': null,
      };
      mockDb.tracks[seedId] = seedTrack;

      // Candidate 1: Different genre, but is a FAVORITE and has high PLAY_COUNT
      const cand1Id = 'cand_fav';
      final cand1 = {
        'id': cand1Id,
        'title': 'Fav Song',
        'artist': 'Artist B',
        'album': 'Album B',
        'genre': 'Jazz',
        'play_count': 50,
        'is_favorite': 1,
        'skip_count': 0,
        'last_played': null,
      };

      // Candidate 2: Different genre, normal track
      const cand2Id = 'cand_norm';
      final cand2 = {
        'id': cand2Id,
        'title': 'Norm Song',
        'artist': 'Artist C',
        'album': 'Album C',
        'genre': 'Jazz',
        'play_count': 0,
        'is_favorite': 0,
        'skip_count': 0,
        'last_played': null,
      };

      mockDb.allTracksList.addAll([seedTrack, cand1, cand2]);

      final recs = await engine.getSimilarTracks(seedId);

      // Favorite & played track should rank higher even though genre does not match
      expect(recs[0], cand1Id);
      expect(recs[1], cand2Id);
    });
  });
}

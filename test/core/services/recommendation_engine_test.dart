import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/services/recommendation_engine.dart';
import 'package:mudoo/core/database/recommendation_data_source.dart';
import 'package:sqflite/sqflite.dart';

class FakeRecommendationDataSource implements RecommendationDataSource {
  final Map<String, Map<String, dynamic>> tracks;

  FakeRecommendationDataSource(this.tracks);

  @override
  Future<Database> get database =>
      throw UnimplementedError('Raw database not used by getSimilarTracks');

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
    if (limit != null && list.length > limit) {
      list = list.sublist(0, limit);
    }
    return list;
  }
}

void main() {
  group('RecommendationEngine - getSimilarTracks Optimization', () {
    late RecommendationEngine engine;
    late Map<String, Map<String, dynamic>> mockTracksData;
    late FakeRecommendationDataSource fakeDataSource;

    setUp(() {
      engine = RecommendationEngine();

      // Create a rich set of tracks
      mockTracksData = {
        'seed_track': {
          'id': 'seed_track',
          'title': 'Seed Track',
          'artist': 'Artist A',
          'album': 'Album X',
          'genre': 'Rock',
          'play_count': 10,
          'is_favorite': 1,
          'skip_count': 1,
          'last_played': DateTime.now().millisecondsSinceEpoch,
        },
        'track_same_genre': {
          'id': 'track_same_genre',
          'title': 'Same Genre Song',
          'artist': 'Artist B',
          'album': 'Album Y',
          'genre': 'Rock',
          'play_count': 2,
          'is_favorite': 0,
          'skip_count': 0,
        },
        'track_same_artist': {
          'id': 'track_same_artist',
          'title': 'Another Artist Song',
          'artist': 'Artist A',
          'album': 'Album Z',
          'genre': 'Jazz',
          'play_count': 5,
          'is_favorite': 0,
          'skip_count': 1,
        },
        'track_high_listening_score': {
          'id': 'track_high_listening_score',
          'title': 'Favorite Pop Song',
          'artist': 'Artist C',
          'album': 'Album W',
          'genre': 'Pop',
          'play_count': 50,
          'is_favorite': 1,
          'skip_count': 0,
          'last_played': DateTime.now().millisecondsSinceEpoch,
        },
        'track_unrelated': {
          'id': 'track_unrelated',
          'title': 'Unrelated Track',
          'artist': 'Artist D',
          'album': 'Album V',
          'genre': 'Classical',
          'play_count': 0,
          'is_favorite': 0,
          'skip_count': 0,
        },
      };

      fakeDataSource = FakeRecommendationDataSource(mockTracksData);
      engine.setDatabaseForTesting(fakeDataSource);
    });

    test('should return empty list if seed track not found', () async {
      final results = await engine.getSimilarTracks('non_existent');
      expect(results, isEmpty);
    });

    test('should recommend similar tracks prioritizing genre, artist, and high listening scores', () async {
      final results = await engine.getSimilarTracks('seed_track', limit: 3);

      expect(results, isNotEmpty);
      expect(results, isNot(contains('seed_track'))); // Should not contain seed track itself

      // Should contain track_same_artist, track_same_genre, track_high_listening_score
      // track_unrelated has extremely low score and shouldn't be first
      expect(results.length, lessThanOrEqualTo(3));
      expect(results, contains('track_same_genre'));
      expect(results, contains('track_same_artist'));
      expect(results, contains('track_high_listening_score'));
    });

    test('should respect the limit parameter', () async {
      final results = await engine.getSimilarTracks('seed_track', limit: 1);
      expect(results.length, equals(1));
    });
  });
}

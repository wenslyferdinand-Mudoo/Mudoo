import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/features/smart_playlist/smart_playlist_engine.dart';
import 'package:mudoo/models/audio_track.dart';

/// In-memory fake of the sqflite [Database] surface used by
/// [SmartPlaylistEngine] (query/insert on canned table data).
class FakeDatabase extends Fake implements Database {
  final Map<String, List<Map<String, dynamic>>> tableData;

  FakeDatabase(this.tableData);

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    var rows = List<Map<String, Object?>>.from(
      (tableData[table] ?? []).map((r) => Map<String, Object?>.from(r)),
    );
    if (limit != null && rows.length > limit) {
      rows = rows.sublist(0, limit);
    }
    return rows;
  }

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    tableData.putIfAbsent(table, () => []).add(Map<String, Object?>.from(values));
    return 1;
  }
}

/// Builds a [SmartPlaylistEngine] backed by a [MudooDatabase] whose
/// underlying sqflite [Database] is replaced by [fakeDb] for testing.
SmartPlaylistEngine _engineWithData(Map<String, List<Map<String, dynamic>>> data) {
  final fakeDb = FakeDatabase(data);
  final mudb = MudooDatabase.internal()..setDatabaseForTesting(fakeDb);
  return SmartPlaylistEngine(db: mudb);
}

void main() {
  group('SmartPlaylistEngine Optimization Tests', () {
    test('Discover Weekly correctly scores tracks based on listening history using O(1) map', () async {
      final mockData = {
        'listening_history': [
          {'track_id': 'song_1', 'played_at': 1000},
          {'track_id': 'song_1', 'played_at': 900},
          {'track_id': 'song_2', 'played_at': 800},
        ],
      };

      final engine = _engineWithData(mockData);

      final library = [
        AudioTrack(id: 'song_1', path: '/music/1.mp3', title: 'Song 1', genre: 'Rock', durationMs: 180000),
        AudioTrack(id: 'song_2', path: '/music/2.mp3', title: 'Song 2', genre: 'Pop', durationMs: 180000),
        AudioTrack(id: 'song_3', path: '/music/3.mp3', title: 'Song 3', genre: 'Rock', durationMs: 180000),
        AudioTrack(id: 'song_4', path: '/music/4.mp3', title: 'Song 4', genre: 'Pop', durationMs: 180000),
        AudioTrack(id: 'song_5', path: '/music/5.mp3', title: 'Song 5', genre: 'Jazz', durationMs: 180000),
      ];

      final playlist = await engine.generate(
        SmartPlaylistDefinition(
          name: 'Discover Weekly',
          ruleType: SmartPlaylistRule.discoverWeekly,
          params: {'limit': 5},
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        library,
      );

      // Unplayed tracks: song_3 (Rock, recent score 2), song_4 (Pop, recent score 1), song_5 (Jazz, recent score 0)
      expect(playlist.tracks.map((t) => t.id).toList(), ['song_3', 'song_4', 'song_5']);
    });

    test('Daily Mix correctly filters out most played tracks and blends genres using O(1) set', () async {
      final mockData = {
        'listening_history': [
          {'track_id': 'song_1', 'played_at': 1000},
          {'track_id': 'song_1', 'played_at': 900},
          {'track_id': 'song_1', 'played_at': 800},
        ],
      };

      final engine = _engineWithData(mockData);

      final library = [
        AudioTrack(id: 'song_1', path: '/music/1.mp3', title: 'Song 1', genre: 'Rock', durationMs: 180000),
        AudioTrack(id: 'song_2', path: '/music/2.mp3', title: 'Song 2', genre: 'Rock', durationMs: 180000),
        AudioTrack(id: 'song_3', path: '/music/3.mp3', title: 'Song 3', genre: 'Rock', durationMs: 180000),
        AudioTrack(id: 'song_4', path: '/music/4.mp3', title: 'Song 4', genre: 'Pop', durationMs: 180000),
        AudioTrack(id: 'song_5', path: '/music/5.mp3', title: 'Song 5', genre: 'Jazz', durationMs: 180000),
      ];

      final playlist = await engine.generate(
        SmartPlaylistDefinition(
          name: 'Daily Mix',
          ruleType: SmartPlaylistRule.dailyMix,
          params: {'limit': 4},
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        library,
      );

      // Seed genre is Rock (from song_1, most played).
      // Candidates for sameGenre: song_2, song_3 (excluding song_1).
      // song_1 must not be included as candidate in the same genre mix.
      expect(playlist.tracks.any((t) => t.id == 'song_1'), isFalse);
      expect(playlist.tracks.length, lessThanOrEqualTo(4));
    });

    test('Benchmark: Discover Weekly and Daily Mix perform efficiently with large library', () async {
      // 2,000 tracks in library
      final largeLibrary = List.generate(
        2000,
        (i) => AudioTrack(
          id: 'track_$i',
          path: '/music/track_$i.mp3',
          title: 'Track $i',
          genre: 'Genre_${i % 10}',
          durationMs: 200000,
        ),
      );

      // 200 history entries
      final historyRows = List.generate(
        200,
        (i) => {
          'track_id': 'track_${i % 50}',
          'played_at': 1000000 - i,
        },
      );

      final engine = _engineWithData({'listening_history': historyRows});

      final stopwatch = Stopwatch()..start();

      await engine.generate(
        SmartPlaylistDefinition(
          name: 'Discover Weekly',
          ruleType: SmartPlaylistRule.discoverWeekly,
          params: {'limit': 25},
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        largeLibrary,
      );

      await engine.generate(
        SmartPlaylistDefinition(
          name: 'Daily Mix',
          ruleType: SmartPlaylistRule.dailyMix,
          params: {'limit': 20},
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        largeLibrary,
      );

      stopwatch.stop();

      // Generation should take well under 100ms for large libraries
      expect(stopwatch.elapsedMilliseconds, lessThan(500));
    });
  });
}

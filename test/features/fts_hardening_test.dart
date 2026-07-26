import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:mudoo/features/lyrics/lyrics_repository.dart';
import 'package:mudoo/features/media_library/services/media_index.dart';
import 'package:mudoo/core_engine/storage/sqlite_helper.dart';

// Fake database class to intercept queries and simulate errors
class FakeDatabase extends Fake implements Database {
  final List<String> executedQueries = [];
  bool shouldThrowOnMatch = true;

  @override
  Future<List<Map<String, Object?>>> rawQuery(String sql, [List<Object?>? arguments]) async {
    executedQueries.add(sql);
    if (shouldThrowOnMatch && sql.contains('MATCH')) {
      throw Exception('SQLite FTS MATCH query syntax error');
    }

    if (sql.contains('LIKE')) {
      // Simulate successful LIKE fallback query execution
      if (sql.contains('media_tracks') || sql.contains('media_tracks_fts')) {
        return [
          {
            'id': 't1',
            'path': '/music/song.mp3',
            'title': 'Test Song',
            'artist': 'Test Artist',
            'duration_ms': 180000,
            'file_size_bytes': 1024,
            'file_extension': 'mp3',
            'last_modified': 0,
            'indexed_at': 0,
            'file_hash': 'h1',
            'has_embedded_art': 0,
            'has_embedded_lyrics': 0,
            'is_metadata_complete': 0,
          }
        ];
      } else if (sql.contains('lyrics_fts')) {
        return [
          {
            'song_id': 'lyrics_song_1',
          }
        ];
      }
    }

    if (sql.contains('MATCH')) {
      if (sql.contains('lyrics_fts')) {
        return [
          {
            'song_id': 'lyrics_song_match_1',
          }
        ];
      } else {
        return [
          {
            'id': 't_match_1',
            'path': '/music/song_match.mp3',
            'title': 'Match Song',
            'artist': 'Match Artist',
            'duration_ms': 180000,
            'file_size_bytes': 1024,
            'file_extension': 'mp3',
            'last_modified': 0,
            'indexed_at': 0,
            'file_hash': 'h_match_1',
            'has_embedded_art': 0,
            'has_embedded_lyrics': 0,
            'is_metadata_complete': 0,
          }
        ];
      }
    }

    return [];
  }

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
    executedQueries.add('SELECT FROM $table WHERE $where');
    if (table == 'media_tracks') {
      return [
        {
          'id': 't2',
          'path': '/music/song2.mp3',
          'title': 'Test Song 2',
          'artist': 'Test Artist 2',
          'duration_ms': 180000,
          'file_size_bytes': 1024,
          'file_extension': 'mp3',
          'last_modified': 0,
          'indexed_at': 0,
          'file_hash': 'h2',
          'has_embedded_art': 0,
          'has_embedded_lyrics': 0,
          'is_metadata_complete': 0,
        }
      ];
    }
    return [];
  }
}

class FakeSQLiteHelper extends Fake implements SQLiteHelper {
  final Database db;

  FakeSQLiteHelper(this.db);

  @override
  Future<Database> get database async => db;
}

void main() {
  group('FTS MATCH Query Hardening Tests', () {
    late FakeDatabase fakeDb;
    late FakeSQLiteHelper fakeHelper;
    late LyricsRepository lyricsRepo;
    late MediaIndex mediaIndex;

    setUp(() {
      fakeDb = FakeDatabase();
      fakeHelper = FakeSQLiteHelper(fakeDb);
      lyricsRepo = LyricsRepository(db: fakeHelper);
      mediaIndex = MediaIndex.instance;
      mediaIndex.setDatabaseForTesting(fakeDb);
    });

    group('LyricsRepository.searchLyrics', () {
      test('should complete successfully using FTS MATCH when syntax is valid', () async {
        fakeDb.shouldThrowOnMatch = false;

        final results = await lyricsRepo.searchLyrics('normal query');

        expect(results, isNotEmpty);
        expect(results.first, equals('lyrics_song_match_1'));
        expect(fakeDb.executedQueries.length, 1);
        expect(fakeDb.executedQueries.first, contains('MATCH'));
      });

      test('should catch syntax errors in FTS MATCH and fallback gracefully to LIKE query', () async {
        fakeDb.shouldThrowOnMatch = true;

        // Syntax-breaking input
        final results = await lyricsRepo.searchLyrics('invalid"query(');

        expect(results, isNotEmpty);
        expect(results.first, equals('lyrics_song_1'));
        expect(fakeDb.executedQueries.length, 2);
        expect(fakeDb.executedQueries[0], contains('MATCH'));
        expect(fakeDb.executedQueries[1], contains('LIKE'));
      });
    });

    group('MediaIndex.search', () {
      test('should complete successfully using FTS MATCH when syntax is valid', () async {
        fakeDb.shouldThrowOnMatch = false;

        final results = await mediaIndex.search('normal query');

        expect(results, isNotEmpty);
        expect(results.first.id, equals('t_match_1'));
        expect(fakeDb.executedQueries.length, 1);
        expect(fakeDb.executedQueries.first, contains('MATCH'));
      });

      test('should catch syntax errors in FTS MATCH and fallback gracefully to query with LIKE', () async {
        fakeDb.shouldThrowOnMatch = true;

        // Syntax-breaking input
        final results = await mediaIndex.search('invalid"query(');

        expect(results, isNotEmpty);
        expect(results.first.id, equals('t2'));
        expect(fakeDb.executedQueries.length, 2);
        expect(fakeDb.executedQueries[0], contains('MATCH'));
        expect(fakeDb.executedQueries[1], contains('media_tracks'));
      });
    });
  });
}

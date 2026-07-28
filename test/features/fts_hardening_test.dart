import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:mockito/mockito.dart';
import 'package:mudoo/features/media_library/services/media_index.dart';
import 'package:mudoo/features/lyrics/lyrics_repository.dart';
import 'package:mudoo/core_engine/storage/sqlite_helper.dart';

class TestMockDatabase extends Mock implements Database {
  final Future<List<Map<String, dynamic>>> Function(String sql, [List<dynamic>? arguments])? onRawQuery;
  final Future<List<Map<String, dynamic>>> Function(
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
  })? onQuery;

  TestMockDatabase({this.onRawQuery, this.onQuery});

  @override
  Future<List<Map<String, dynamic>>> rawQuery(String sql, [List<dynamic>? arguments]) {
    if (onRawQuery != null) {
      return onRawQuery!(sql, arguments);
    }
    return Future.value([]);
  }

  @override
  Future<List<Map<String, dynamic>>> query(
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
  }) {
    if (onQuery != null) {
      return onQuery!(
        table,
        distinct: distinct,
        columns: columns,
        where: where,
        whereArgs: whereArgs,
        groupBy: groupBy,
        having: having,
        orderBy: orderBy,
        limit: limit,
        offset: offset,
      );
    }
    return Future.value([]);
  }
}

void main() {
  group('FTS Hardening and Resilience Tests', () {
    test('MediaIndex.search fallback should activate on FTS syntax error', () async {
      bool ftsQueryAttempted = false;
      bool fallbackQueryAttempted = false;

      final mockDb = TestMockDatabase(
        onRawQuery: (sql, [arguments]) async {
          if (sql.contains('media_tracks_fts MATCH')) {
            ftsQueryAttempted = true;
            throw Exception('FTS expression tree is too large / syntax error');
          }
          return [];
        },
        onQuery: (table, {distinct, columns, where, whereArgs, groupBy, having, orderBy, limit, offset}) async {
          if (table == 'media_tracks') {
            fallbackQueryAttempted = true;
            return [
              {
                'id': 'fallback-track-1',
                'path': '/music/song1.mp3',
                'title': 'Fallback Song 1',
                'artist': 'Artist 1',
                'album': 'Album 1',
                'file_size_bytes': 1000,
                'file_extension': 'mp3',
                'last_modified': 0,
                'indexed_at': 0,
                'media_type': 'music',
                'index_status': 'indexed',
                'file_hash': 'hash1',
              }
            ];
          }
          return [];
        },
      );

      // Inject mock database
      MediaIndex.instance.setDatabaseForTesting(mockDb);

      // Perform search with potentially invalid FTS syntax
      final results = await MediaIndex.instance.search('invalid"fts(query');

      expect(ftsQueryAttempted, isTrue);
      expect(fallbackQueryAttempted, isTrue);
      expect(results, hasLength(1));
      expect(results[0].id, equals('fallback-track-1'));
      expect(results[0].title, equals('Fallback Song 1'));

      // Clean up testing database
      MediaIndex.instance.setDatabaseForTesting(null);
    });

    test('MediaIndex.search should return normal FTS results on success', () async {
      bool ftsQueryAttempted = false;

      final mockDb = TestMockDatabase(
        onRawQuery: (sql, [arguments]) async {
          if (sql.contains('media_tracks_fts MATCH')) {
            ftsQueryAttempted = true;
            return [
              {
                'id': 'fts-track-1',
                'path': '/music/song1.mp3',
                'title': 'FTS Song 1',
                'artist': 'Artist 1',
                'album': 'Album 1',
                'file_size_bytes': 1000,
                'file_extension': 'mp3',
                'last_modified': 0,
                'indexed_at': 0,
                'media_type': 'music',
                'index_status': 'indexed',
                'file_hash': 'hash1',
              }
            ];
          }
          return [];
        },
      );

      MediaIndex.instance.setDatabaseForTesting(mockDb);

      final results = await MediaIndex.instance.search('normal search');

      expect(ftsQueryAttempted, isTrue);
      expect(results, hasLength(1));
      expect(results[0].id, equals('fts-track-1'));
      expect(results[0].title, equals('FTS Song 1'));

      MediaIndex.instance.setDatabaseForTesting(null);
    });

    test('LyricsRepository.searchLyrics fallback should activate on FTS syntax error', () async {
      bool ftsQueryAttempted = false;
      bool fallbackQueryAttempted = false;

      final mockDb = TestMockDatabase(
        onRawQuery: (sql, [arguments]) async {
          if (sql.contains('lyrics_fts WHERE content MATCH')) {
            ftsQueryAttempted = true;
            throw Exception('FTS Match syntax error');
          }
          return [];
        },
        onQuery: (table, {distinct, columns, where, whereArgs, groupBy, having, orderBy, limit, offset}) async {
          if (table == 'lyrics') {
            fallbackQueryAttempted = true;
            return [
              {'song_id': 'song-id-fallback'}
            ];
          }
          return [];
        },
      );

      // Inject mock database into SQLiteHelper
      SQLiteHelper.setDatabaseForTesting(mockDb);

      final repository = LyricsRepository();
      final songIds = await repository.searchLyrics('invalid"fts"query');

      expect(ftsQueryAttempted, isTrue);
      expect(fallbackQueryAttempted, isTrue);
      expect(songIds, hasLength(1));
      expect(songIds[0], equals('song-id-fallback'));

      SQLiteHelper.setDatabaseForTesting(null);
    });

    test('LyricsRepository.searchLyrics should return normal FTS results on success', () async {
      bool ftsQueryAttempted = false;

      final mockDb = TestMockDatabase(
        onRawQuery: (sql, [arguments]) async {
          if (sql.contains('lyrics_fts WHERE content MATCH')) {
            ftsQueryAttempted = true;
            return [
              {'song_id': 'song-id-fts'}
            ];
          }
          return [];
        },
      );

      SQLiteHelper.setDatabaseForTesting(mockDb);

      final repository = LyricsRepository();
      final songIds = await repository.searchLyrics('normal search');

      expect(ftsQueryAttempted, isTrue);
      expect(songIds, hasLength(1));
      expect(songIds[0], equals('song-id-fts'));

      SQLiteHelper.setDatabaseForTesting(null);
    });
  });
}

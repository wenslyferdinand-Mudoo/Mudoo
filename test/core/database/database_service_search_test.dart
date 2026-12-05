import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:mudoo/core/database/database_service.dart';

class _SearchRecordingDatabase extends Fake implements Database {
  String? rawSql;
  List<Object?>? rawArgs;
  String? whereClause;
  List<Object?>? whereArgs;
  int? queryLimit;
  bool failFts = false;

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    rawSql = sql;
    rawArgs = arguments;
    if (failFts) throw Exception('FTS parser rejected expression');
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
    whereClause = where;
    this.whereArgs = whereArgs;
    queryLimit = limit;
    return [];
  }
}

void main() {
  group('MudooDatabase bounded local search', () {
    late MudooDatabase database;
    late _SearchRecordingDatabase fakeDb;

    setUp(() {
      database = MudooDatabase();
      fakeDb = _SearchRecordingDatabase();
      database.setDatabaseForTesting(fakeDb);
    });

    test('ignores empty and oversized search input before database access', () async {
      expect(await database.searchTracks('   '), isEmpty);
      expect(await database.searchTracks('a' * 257), isEmpty);
      expect(fakeDb.rawSql, isNull);
    });

    test('quotes FTS tokens and binds a bounded result limit', () async {
      await database.searchTracks('rock OR "jazz"');

      expect(fakeDb.rawSql, contains('tracks_fts MATCH ?'));
      expect(fakeDb.rawArgs, ['"rock"* AND "OR"* AND """jazz"""*', 100]);
      expect(fakeDb.rawSql, contains('LIMIT ?'));
    });

    test('LIKE fallback escapes wildcard input and caps results', () async {
      fakeDb.failFts = true;

      await database.searchTracks(r'100%_\mix');

      expect(fakeDb.whereClause, contains("ESCAPE '\\'"));
      expect(fakeDb.whereArgs?.first, r'%100\%\_\\mix%');
      expect(fakeDb.queryLimit, 100);
    });

    test('playlist and lyric FTS searches also apply the result cap', () async {
      await database.searchPlaylists('focus mix');
      expect(fakeDb.rawArgs?.last, 100);

      await database.searchLyrics('focus mix');
      expect(fakeDb.rawArgs?.last, 100);
      expect(fakeDb.rawSql, contains('LIMIT ?'));
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:mudoo/features/media_library/services/media_index.dart';

class _RecordingDatabase extends Fake implements Database {
  String? sql;
  List<Object?>? arguments;
  String? where;
  List<Object?>? whereArgs;
  int? limit;
  bool failFts = false;

  @override
  Future<List<Map<String, Object?>>> rawQuery(String query, [List<Object?>? args]) async {
    sql = query;
    arguments = args;
    if (failFts) throw StateError('simulated FTS parser failure');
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
    this.where = where;
    this.whereArgs = whereArgs;
    this.limit = limit;
    return [];
  }
}

void main() {
  group('MediaIndex bounded search', () {
    late MediaIndex index;
    late _RecordingDatabase database;

    setUp(() {
      index = MediaIndex();
      database = _RecordingDatabase();
      index.setDatabaseForTesting(database);
    });

    test('rejects empty and oversized input before querying SQLite', () async {
      expect(await index.search('  '), isEmpty);
      expect(await index.search('x' * 257), isEmpty);
      expect(database.sql, isNull);
    });

    test('quotes FTS tokens and clamps requested result count', () async {
      await index.search('ambient OR jazz', limit: 500);
      expect(database.sql, contains('media_tracks_fts MATCH ?'));
      expect(database.arguments, ['"ambient"* AND "OR"* AND "jazz"*', 100]);
    });

    test('LIKE fallback escapes wildcards and enforces the lower limit', () async {
      database.failFts = true;
      await index.search(r'100%_\\mix', limit: 0);
      expect(database.where, contains("ESCAPE '\\\\'"));
      expect(database.whereArgs?.first, r'%100\\%\\_\\\\\\mix%');
      expect(database.limit, 1);
    });
  });
}

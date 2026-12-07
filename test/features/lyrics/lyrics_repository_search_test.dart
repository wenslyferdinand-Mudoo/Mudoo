import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:mudoo/core_engine/storage/sqlite_helper.dart';
import 'package:mudoo/features/lyrics/lyrics_repository.dart';

class _RecordingDatabase extends Fake implements Database {
  String? sql;
  List<Object?>? arguments;
  bool failFts = false;

  @override
  Future<void> close() async {}

  @override
  Future<List<Map<String, Object?>>> rawQuery(String query, [List<Object?>? args]) async {
    sql = query;
    arguments = args;
    if (failFts) {
      failFts = false; // Fail only the FTS query; allow the LIKE fallback to run.
      throw StateError('simulated FTS parser failure');
    }
    return [];
  }
}

void main() {
  group('LyricsRepository bounded search', () {
    late SQLiteHelper helper;
    late _RecordingDatabase database;

    setUp(() {
      helper = SQLiteHelper();
      database = _RecordingDatabase();
      helper.setDatabaseForTesting(database);
    });

    tearDown(() async {
      await helper.close();
    });

    test('rejects empty and oversized input without querying SQLite', () async {
      final repository = LyricsRepository(db: helper);
      expect(await repository.searchLyrics('  '), isEmpty);
      expect(await repository.searchLyrics('x' * 257), isEmpty);
      expect(database.sql, isNull);
    });

    test('quotes FTS tokens and binds the result cap', () async {
      final repository = LyricsRepository(db: helper);
      await repository.searchLyrics('ambient OR "jazz"');
      expect(database.sql, contains('content MATCH ?'));
      expect(database.sql, contains('LIMIT ?'));
      expect(database.arguments, ['"ambient"* AND "OR"* AND """jazz"""*', 100]);
    });

    test('escapes LIKE wildcards when FTS fails', () async {
      database.failFts = true;
      final repository = LyricsRepository(db: helper);
      await repository.searchLyrics(r'100%_\mix');
      expect(database.sql, contains("LIKE ? ESCAPE '\\'"));
      expect(database.arguments, [r'%100\%\_\\mix%', 100]);
    });
  });
}

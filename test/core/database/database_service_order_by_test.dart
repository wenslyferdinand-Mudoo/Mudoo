import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:mudoo/core/database/database_service.dart';

class _RecordingDatabase extends Fake implements Database {
  String? capturedOrderBy;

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
    capturedOrderBy = orderBy;
    return [];
  }
}

void main() {
  group('MudooDatabase track ORDER BY validation', () {
    late MudooDatabase database;
    late _RecordingDatabase fakeDb;

    setUp(() {
      database = MudooDatabase();
      fakeDb = _RecordingDatabase();
      database.setDatabaseForTesting(fakeDb);
    });

    test('preserves the existing date-added sort', () async {
      await database.getAllTracks(orderBy: 'date_added DESC');
      expect(fakeDb.capturedOrderBy, 'date_added DESC');
    });

    test('preserves the discovery playlist random sort', () async {
      await database.getAllTracks(orderBy: 'RANDOM()');
      expect(fakeDb.capturedOrderBy, 'RANDOM()');
    });

    test('allows safe multi-column sorting', () async {
      await database.getAllTracks(orderBy: 'artist ASC, title DESC');
      expect(fakeDb.capturedOrderBy, 'artist ASC, title DESC');
    });

    test('falls back for SQL metacharacters and injected statements', () async {
      await database.getAllTracks(
        orderBy: 'title DESC; DROP TABLE tracks; --',
      );
      expect(fakeDb.capturedOrderBy, 'date_added DESC');
    });

    test('falls back for unsupported SQL expressions', () async {
      await database.getAllTracks(orderBy: 'title COLLATE NOCASE');
      expect(fakeDb.capturedOrderBy, 'date_added DESC');
    });

    test('falls back for unknown columns', () async {
      await database.getAllTracks(orderBy: 'password_hash DESC');
      expect(fakeDb.capturedOrderBy, 'date_added DESC');
    });
  });
}

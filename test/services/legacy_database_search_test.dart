import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:mudoo/services/database_service.dart';

class _RecordingDatabase extends Fake implements Database {
  String? sql;
  List<Object?>? arguments;

  @override
  Future<void> close() async {}

  @override
  Future<List<Map<String, Object?>>> rawQuery(String query, [List<Object?>? args]) async {
    sql = query;
    arguments = args;
    return [];
  }
}

void main() {
  group('Legacy DatabaseService bounded search', () {
    late Directory directory;
    late _RecordingDatabase database;
    late DatabaseService service;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('mudoo_legacy_search_');
      database = _RecordingDatabase();
      service = DatabaseService.forTesting(
        documentsDirectoryProvider: () async => directory,
        databaseOpener: (_, {version, onCreate, onUpgrade}) async => database,
      );
      await service.initialize();
    });

    tearDown(() async {
      await service.close();
      await directory.delete(recursive: true);
    });

    test('rejects empty and oversized input without executing a query', () async {
      expect(await service.searchTracks('  '), isEmpty);
      expect(await service.searchTracks('x' * 257), isEmpty);
      expect(database.sql, isNull);
    });

    test('escapes LIKE wildcards and binds a capped result limit', () async {
      await service.searchTracks(r'100%_\mix', limit: 500);
      expect(database.sql, contains("LIKE ? ESCAPE '\\'"));
      expect(database.arguments, [
        r'%100\%\_\\mix%',
        r'%100\%\_\\mix%',
        r'%100\%\_\\mix%',
        r'100\%\_\\mix%',
        r'100\%\_\\mix%',
        100,
      ]);
    });
  });
}

// cspell:disable
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/core/services/media_cache_manager.dart';
import 'package:mudoo/core/services/play_history_service.dart';

class FakeTransaction implements Transaction {
  final List<String> deletedTables = [];
  final List<String> updatedQueries = [];

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) async {
    deletedTables.add(table);
    return 1;
  }

  @override
  Future<int> rawUpdate(String sql, [List<Object?>? arguments]) async {
    updatedQueries.add(sql);
    return 1;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeDatabase implements Database {
  final FakeTransaction fakeTxn = FakeTransaction();

  @override
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action, {bool? exclusive}) {
    return action(fakeTxn);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async {
        if (methodCall.method == 'getApplicationDocumentsDirectory') {
          return './test_documents';
        }
        if (methodCall.method == 'getTemporaryDirectory') {
          return './test_temp';
        }
        return null;
      },
    );
  });

  tearDownAll(() async {
    // Clean up directories created during testing
    final docsDir = Directory('./test_documents');
    if (await docsDir.exists()) {
      await docsDir.delete(recursive: true);
    }
    final tempDir = Directory('./test_temp');
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Privacy Data Deletion Tests', () {
    test('PlayHistoryService clearHistory clears SharedPreferences and local cache', () async {
      SharedPreferences.setMockInitialValues({
        'mudoo_play_stats': '{"track1": {"trackId": "track1", "playCount": 5, "isFavorite": true}}',
        'mudoo_recent_tracks': ['track1'],
      });

      final historyService = PlayHistoryService();
      await historyService.initialize();

      expect(historyService.getPlayCount('track1'), equals(5));
      expect(historyService.recentTrackIds, contains('track1'));

      await historyService.clearHistory();

      expect(historyService.getPlayCount('track1'), equals(0));
      expect(historyService.recentTrackIds, isEmpty);
    });

    test('MudooDatabase clearListeningHistory purges database tables and resets metrics', () async {
      final databaseService = MudooDatabase();
      final fakeDb = FakeDatabase();
      databaseService.setDatabaseForTesting(fakeDb);

      await databaseService.clearListeningHistory();

      expect(fakeDb.fakeTxn.deletedTables, contains('listening_history'));
      expect(fakeDb.fakeTxn.deletedTables, contains('listening_analytics'));
      expect(
        fakeDb.fakeTxn.updatedQueries.first,
        contains('UPDATE tracks SET play_count = 0'),
      );
    });

    test('MediaCacheManager clearAllCache recursively purges cache and temporary folders', () async {
      // Setup test folders and dummy files
      final artDir = Directory('./test_documents/mudoo_art');
      await artDir.create(recursive: true);
      final dummyArtFile = File('${artDir.path}/test_art.jpg');
      await dummyArtFile.writeAsString('dummy data');

      final tempDir = Directory('./test_temp');
      await tempDir.create(recursive: true);
      final dummyTempFile = File('${tempDir.path}/test_temp.txt');
      await dummyTempFile.writeAsString('dummy temp data');

      expect(await dummyArtFile.exists(), isTrue);
      expect(await dummyTempFile.exists(), isTrue);

      final cacheManager = MediaCacheManager();
      await cacheManager.clearAllCache();

      expect(await dummyArtFile.exists(), isFalse);
      expect(await dummyTempFile.exists(), isFalse);
    });
  });
}

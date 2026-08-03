import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:mockito/mockito.dart';

import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/core/services/media_cache_manager.dart';
import 'package:mudoo/core/services/play_history_service.dart';

// Fake implementations for sqflite Database and Transaction
class MockDatabase extends Fake implements Database {
  final List<String> deletedTables = [];
  final List<String> updatedTables = [];
  final Map<String, Map<String, dynamic>> updatedValues = {};

  @override
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action, {bool? exclusive}) async {
    final txn = MockTransaction(this);
    return await action(txn);
  }
}

class MockTransaction extends Fake implements Transaction {
  final MockDatabase db;
  MockTransaction(this.db);

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) async {
    db.deletedTables.add(table);
    return 1;
  }

  @override
  Future<int> update(String table, Map<String, Object?> values, {String? where, List<Object?>? whereArgs, ConflictAlgorithm? conflictAlgorithm}) async {
    db.updatedTables.add(table);
    db.updatedValues[table] = values;
    return 1;
  }
}

// Fake path provider platform
class FakePathProviderPlatform extends Fake with MockPlatformInterfaceMixin implements PathProviderPlatform {
  final String tempPath;
  final String docPath;
  FakePathProviderPlatform({required this.tempPath, required this.docPath});

  @override
  Future<String?> getTemporaryPath() async => tempPath;

  @override
  Future<String?> getApplicationDocumentsPath() async => docPath;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Directory docDir;
  late String tempPath;
  late String docPath;

  setUp(() async {
    // Create actual temporary directories on disk for the test run
    final systemTemp = Directory.systemTemp;
    tempDir = await systemTemp.createTemp('mudoo_privacy_test_temp_');
    docDir = await systemTemp.createTemp('mudoo_privacy_test_doc_');
    tempPath = tempDir.path;
    docPath = docDir.path;

    // Register fake path provider platform
    PathProviderPlatform.instance = FakePathProviderPlatform(
      tempPath: tempPath,
      docPath: docPath,
    );

    // Initialize SharedPreferences with mocked values
    SharedPreferences.setMockInitialValues({
      'mudoo_play_stats': jsonEncode({
        't1': {'trackId': 't1', 'playCount': 5, 'isFavorite': true}
      }),
      'mudoo_recent_tracks': ['t1'],
    });
  });

  tearDown(() async {
    // Clean up directories after the test
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
    if (docDir.existsSync()) {
      await docDir.delete(recursive: true);
    }
  });

  group('Privacy settings & Deception-Free User Data Deletion', () {
    test('clearListeningHistory should delete SQLite rows and reset tracks and clear PlayHistoryService SharedPreferences', () async {
      final mockDb = MockDatabase();
      MudooDatabase().setDatabaseForTesting(mockDb);

      // Verify initial SharedPreferences setup
      final historyService = PlayHistoryService();
      await historyService.initialize();
      expect(historyService.getPlayCount('t1'), equals(5));
      expect(historyService.recentTrackIds, contains('t1'));

      // Perform clear listening history
      await MudooDatabase().clearListeningHistory();

      // 1. Verify database queries were executed correctly within a transaction
      expect(mockDb.deletedTables, contains('listening_history'));
      expect(mockDb.deletedTables, contains('listening_analytics'));
      expect(mockDb.updatedTables, contains('tracks'));
      expect(mockDb.updatedValues['tracks'], equals({
        'play_count': 0,
        'skip_count': 0,
        'last_played': null,
      }));

      // 2. Verify SharedPreferences/in-memory history cache was cleared
      expect(historyService.getPlayCount('t1'), equals(0));
      expect(historyService.recentTrackIds, isEmpty);
    });

    test('clearAllCache should purge mudoo_art artwork files and temporary directory files from disk', () async {
      // 1. Create a dummy artwork file inside the mudoo_art directory
      final artDir = Directory('$docPath/mudoo_art');
      await artDir.create(recursive: true);
      final artFile = File('${artDir.path}/artwork1.png');
      await artFile.writeAsString('fake-art-bytes');

      // 2. Create a dummy temporary file inside the temporary directory
      final tempFile = File('$tempPath/temp1.tmp');
      await tempFile.writeAsString('fake-temp-bytes');

      // Verify files exist before clear
      expect(artFile.existsSync(), isTrue);
      expect(tempFile.existsSync(), isTrue);

      // Perform clear cache
      await MediaCacheManager().clearAllCache();

      // Verify files and directories are recursively deleted or cleared
      expect(artFile.existsSync(), isFalse);
      expect(tempFile.existsSync(), isFalse);
    });
  });
}

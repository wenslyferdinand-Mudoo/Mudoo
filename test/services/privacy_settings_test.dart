import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/core/services/media_cache_manager.dart';

class FakeTransaction extends Fake implements Transaction {
  final List<String> deletedTables = [];
  final List<String> updatedQueries = [];

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) async {
    deletedTables.add(table);
    return 0;
  }

  @override
  Future<int> rawUpdate(String sql, [List<Object?>? arguments]) async {
    updatedQueries.add(sql);
    return 0;
  }
}

class FakeDatabase extends Fake implements Database {
  final FakeTransaction transactionInstance = FakeTransaction();

  @override
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action, {bool? exclusive}) async {
    return await action(transactionInstance);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String mockTempPath = './test_temp_cache';
  const String mockAppDocPath = './test_app_doc_cache';

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async {
        if (methodCall.method == 'getTemporaryDirectory') {
          return mockTempPath;
        }
        if (methodCall.method == 'getApplicationDocumentsDirectory') {
          return mockAppDocPath;
        }
        return null;
      },
    );
  });

  setUp(() async {
    // Reset test directories
    final tempDir = Directory(mockTempPath);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
    await tempDir.create(recursive: true);

    final appDocDir = Directory(mockAppDocPath);
    if (await appDocDir.exists()) {
      await appDocDir.delete(recursive: true);
    }
    await appDocDir.create(recursive: true);
  });

  tearDown(() async {
    // Clean up test directories
    final tempDir = Directory(mockTempPath);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }

    final appDocDir = Directory(mockAppDocPath);
    if (await appDocDir.exists()) {
      await appDocDir.delete(recursive: true);
    }

    // Reset database injection
    MudooDatabase().setDatabaseForTesting(null);
  });

  group('Privacy settings & User Data Deletion Tests', () {
    test('MudooDatabase.clearListeningHistory purges history and analytics tables and resets track attributes', () async {
      final fakeDb = FakeDatabase();
      MudooDatabase().setDatabaseForTesting(fakeDb);

      await MudooDatabase().clearListeningHistory();

      // Verify transaction actions
      final txn = fakeDb.transactionInstance;
      expect(txn.deletedTables, contains('listening_history'));
      expect(txn.deletedTables, contains('listening_analytics'));
      expect(txn.updatedQueries, anyElement(contains('UPDATE tracks SET play_count = 0')));
    });

    test('MediaCacheManager.clearAllCache deletes mudoo_art artwork and temporary directory contents', () async {
      // Create some dummy files in test paths to verify deletion
      final artDir = Directory('$mockAppDocPath/mudoo_art');
      await artDir.create(recursive: true);
      final dummyArtFile = File('${artDir.path}/dummy_cover.jpg');
      await dummyArtFile.writeAsString('fake image bytes');

      final tempDir = Directory(mockTempPath);
      final dummyTempFile = File('${tempDir.path}/temp_lyrics.lrc');
      await dummyTempFile.writeAsString('fake lyrics');

      // Verify files exist before clear
      expect(await dummyArtFile.exists(), isTrue);
      expect(await dummyTempFile.exists(), isTrue);

      // Invoke clearAllCache
      await MediaCacheManager().clearAllCache();

      // Verify artDir directory is deleted or empty
      expect(await artDir.exists(), isFalse);

      // Verify temporary directory contents are deleted
      expect(await dummyTempFile.exists(), isFalse);
    });
  });
}

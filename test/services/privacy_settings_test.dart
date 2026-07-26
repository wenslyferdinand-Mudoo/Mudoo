import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/core/services/media_cache_manager.dart';

class FakeDatabase extends Fake implements Database {
  final List<String> deletedTables = [];
  final List<String> updatedTables = [];
  Map<String, dynamic>? lastUpdatedValues;

  @override
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action, {bool? exclusive}) async {
    final fakeTxn = FakeTransaction(this);
    return await action(fakeTxn);
  }
}

class FakeTransaction extends Fake implements Transaction {
  final FakeDatabase db;
  FakeTransaction(this.db);

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) async {
    db.deletedTables.add(table);
    return 1;
  }

  @override
  Future<int> update(String table, Map<String, Object?> values, {String? where, List<Object?>? whereArgs, ConflictAlgorithm? conflictAlgorithm}) async {
    db.updatedTables.add(table);
    db.lastUpdatedValues = values;
    return 1;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Mock path_provider platform channel
  const MethodChannel channel = MethodChannel('plugins.flutter.io/path_provider');
  channel.setMockMethodCallHandler((MethodCall methodCall) async {
    if (methodCall.method == 'getApplicationDocumentsDirectory') {
      return './test_documents';
    }
    if (methodCall.method == 'getTemporaryDirectory') {
      return './test_temp';
    }
    return null;
  });

  group('Deception-Free User Data Deletion', () {
    late FakeDatabase fakeDb;

    setUp(() {
      fakeDb = FakeDatabase();
      MudooDatabase().setDatabaseForTesting(fakeDb);
    });

    tearDown(() async {
      // Clean up test directories if created
      final docDir = Directory('./test_documents');
      if (docDir.existsSync()) {
        try {
          docDir.deleteSync(recursive: true);
        } catch (_) {}
      }
      final tempDir = Directory('./test_temp');
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    test('clearListeningHistory should delete listening tables and reset play count/last played attributes', () async {
      await MudooDatabase().clearListeningHistory();

      expect(fakeDb.deletedTables, contains('listening_history'));
      expect(fakeDb.deletedTables, contains('listening_analytics'));
      expect(fakeDb.updatedTables, contains('tracks'));
      expect(fakeDb.lastUpdatedValues, isNotNull);
      expect(fakeDb.lastUpdatedValues!['play_count'], equals(0));
      expect(fakeDb.lastUpdatedValues!['last_played'], isNull);
    });

    test('clearAllCache should delete files in mudoo_art and temporary directory', () async {
      // Setup mock files
      final artDir = Directory('./test_documents/mudoo_art');
      artDir.createSync(recursive: true);
      final dummyArt = File('${artDir.path}/dummy_art.jpg')..writeAsStringSync('art-content');

      final tempDir = Directory('./test_temp');
      tempDir.createSync(recursive: true);
      final dummyTemp = File('${tempDir.path}/dummy_temp.txt')..writeAsStringSync('temp-content');

      expect(dummyArt.existsSync(), isTrue);
      expect(dummyTemp.existsSync(), isTrue);

      await MediaCacheManager().clearAllCache();

      expect(dummyArt.existsSync(), isFalse);
      expect(dummyTemp.existsSync(), isFalse);
    });
  });
}

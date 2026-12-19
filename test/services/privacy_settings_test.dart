import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/core/services/media_cache_manager.dart';

class FakeDatabase extends Fake implements Database {
  final FakeTransaction fakeTxn = FakeTransaction();

  @override
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action, {bool? exclusive}) async {
    return await action(fakeTxn);
  }
}

class FakeTransaction extends Fake implements Transaction {
  final List<String> deletedTables = [];
  final Map<String, Map<String, dynamic>> updatedTables = {};

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) async {
    deletedTables.add(table);
    return 1;
  }

  @override
  Future<int> update(String table, Map<String, Object?> values, {String? where, List<Object?>? whereArgs, ConflictAlgorithm? conflictAlgorithm}) async {
    updatedTables[table] = values;
    return 1;
  }
}

// Custom mock for PathProviderPlatform to supply custom document/temp directories
class MockPathProviderPlatform extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  final String tempPath;
  final String appDocPath;

  MockPathProviderPlatform({required this.tempPath, required this.appDocPath});

  @override
  Future<String?> getTemporaryPath() async => tempPath;

  @override
  Future<String?> getApplicationDocumentsPath() async => appDocPath;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Directory docDir;
  late MockPathProviderPlatform mockPathProvider;

  setUp(() async {
    // Setup actual temporary directories on system for the test
    tempDir = await Directory.systemTemp.createTemp('privacy_test_temp_');
    docDir = await Directory.systemTemp.createTemp('privacy_test_doc_');

    mockPathProvider = MockPathProviderPlatform(
      tempPath: tempDir.path,
      appDocPath: docDir.path,
    );
    PathProviderPlatform.instance = mockPathProvider;
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
    if (docDir.existsSync()) {
      await docDir.delete(recursive: true);
    }
  });

  group('Privacy Settings Operations', () {
    test('clearListeningHistory should successfully delete history and reset track stats', () async {
      final fakeDb = FakeDatabase();
      MudooDatabase.instance.setDatabaseForTesting(fakeDb);

      await MudooDatabase.instance.clearListeningHistory();

      // Verify transaction actions
      expect(fakeDb.fakeTxn.deletedTables, contains('listening_history'));
      expect(fakeDb.fakeTxn.deletedTables, contains('listening_analytics'));
      expect(fakeDb.fakeTxn.updatedTables.containsKey('tracks'), isTrue);

      final trackUpdates = fakeDb.fakeTxn.updatedTables['tracks']!;
      expect(trackUpdates['play_count'], equals(0));
      expect(trackUpdates['skip_count'], equals(0));
      expect(trackUpdates['last_played'], isNull);
    });

    test('clearAllCache should delete mudoo_art directory and temporary files', () async {
      // 1. Create simulated cache files
      final artDir = Directory('${docDir.path}/mudoo_art');
      await artDir.create(recursive: true);
      final dummyArtFile = File('${artDir.path}/dummy_art.jpg');
      await dummyArtFile.writeAsString('fake_image_bytes');

      final dummyTempFile = File('${tempDir.path}/dummy_temp.tmp');
      await dummyTempFile.writeAsString('fake_temp_bytes');

      // Verify they exist
      expect(await dummyArtFile.exists(), isTrue);
      expect(await dummyTempFile.exists(), isTrue);

      // 2. Perform clearAllCache
      await MediaCacheManager().clearAllCache();

      // 3. Verify files/directories are deleted
      expect(await dummyArtFile.exists(), isFalse);
      expect(await artDir.exists(), isFalse);
      expect(await dummyTempFile.exists(), isFalse);
    });
  });
}

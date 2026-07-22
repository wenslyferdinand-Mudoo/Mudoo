// cspell:disable
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:mudoo/core/services/media_cache_manager.dart';

class MockPathProviderPlatform extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String tempPath;
  final String docPath;

  MockPathProviderPlatform({required this.tempPath, required this.docPath});

  @override
  Future<String?> getTemporaryPath() async => tempPath;

  @override
  Future<String?> getApplicationDocumentsPath() async => docPath;
}

void main() {
  group('Privacy Settings & Cache Clearing Tests', () {
    late Directory tempDir;
    late Directory docDir;
    late MockPathProviderPlatform mockPathProvider;

    setUp(() async {
      // Create actual directories in the system temp directory
      tempDir = await Directory.systemTemp.createTemp('mudoo_test_temp_');
      docDir = await Directory.systemTemp.createTemp('mudoo_test_doc_');

      mockPathProvider = MockPathProviderPlatform(
        tempPath: tempDir.path,
        docPath: docDir.path,
      );
      PathProviderPlatform.instance = mockPathProvider;
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
      if (docDir.existsSync()) {
        docDir.deleteSync(recursive: true);
      }
    });

    test('MediaCacheManager.clearAllCache() should completely purge artwork and temp cache', () async {
      // 1. Setup mock artwork directory and files
      final artDir = Directory('${docDir.path}/mudoo_art');
      await artDir.create(recursive: true);
      final fakeArtFile = File('${artDir.path}/test_cover.jpg');
      await fakeArtFile.writeAsString('fake-jpeg-data');

      // 2. Setup mock temp directory and files
      final fakeTempFile = File('${tempDir.path}/temp_cache_data.txt');
      await fakeTempFile.writeAsString('fake-cached-lyrics-or-ai');

      // Verify they exist before cleanup
      expect(fakeArtFile.existsSync(), isTrue);
      expect(fakeTempFile.existsSync(), isTrue);

      // 3. Trigger actual cache purge
      await MediaCacheManager().clearAllCache();

      // 4. Verify everything is deleted
      expect(fakeArtFile.existsSync(), isFalse);
      expect(fakeTempFile.existsSync(), isFalse);
      expect(artDir.existsSync(), isFalse);
    });
  });
}

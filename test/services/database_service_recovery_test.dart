import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/services/database_service.dart';

void main() {
  group('DatabaseService initialization failure', () {
    late Directory temporaryDirectory;
    late File existingDatabase;
    late List<int> originalBytes;

    setUp(() async {
      temporaryDirectory = await Directory.systemTemp.createTemp(
        'mudoo_database_recovery_test_',
      );
      existingDatabase = File('${temporaryDirectory.path}/mudoo.db');
      originalBytes = [0x53, 0x51, 0x4c, 0x69, 0x74, 0x65, 0x00, 0xff];
      await existingDatabase.writeAsBytes(originalBytes);
    });

    tearDown(() async {
      await temporaryDirectory.delete(recursive: true);
    });

    test('preserves the existing file and reports the open error', () async {
      final service = DatabaseService.forTesting(
        documentsDirectoryProvider: () async => temporaryDirectory,
        databaseOpener: (_, {version, onCreate, onUpgrade}) async =>
            throw StateError('simulated open error'),
      );

      await expectLater(service.initialize(), throwsA(isA<StateError>()));

      expect(await existingDatabase.exists(), isTrue);
      expect(await existingDatabase.readAsBytes(), equals(originalBytes));
      expect(service.getDatabase(), isNull);
    });
  });
}

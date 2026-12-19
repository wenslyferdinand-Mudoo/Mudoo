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

    test('backs up database and SQLite sidecars before reset', () async {
      final walFile = File('${existingDatabase.path}-wal');
      final shmFile = File('${existingDatabase.path}-shm');
      const walBytes = [0x57, 0x41, 0x4c, 0x2d, 0x44, 0x41, 0x54, 0x41];
      const shmBytes = [0x53, 0x48, 0x4d, 0x2d, 0x44, 0x41, 0x54, 0x41];
      await walFile.writeAsBytes(walBytes);
      await shmFile.writeAsBytes(shmBytes);

      final service = DatabaseService.forTesting(
        documentsDirectoryProvider: () async => temporaryDirectory,
        databaseOpener: (_, {version, onCreate, onUpgrade}) async =>
            throw StateError('simulated reset reopen error'),
      );

      await expectLater(service.resetDatabase(), throwsA(isA<StateError>()));

      final files = await temporaryDirectory.list().toList();
      final mainBackups = files.whereType<File>().where((file) {
        final fileName = file.uri.pathSegments.last;
        const prefix = 'mudoo.db.backup.';
        if (!fileName.startsWith(prefix)) return false;
        return int.tryParse(fileName.substring(prefix.length)) != null;
      }).toList();

      expect(mainBackups, hasLength(1));
      final backupPath = mainBackups.single.path;
      expect(await File(backupPath).readAsBytes(), equals(originalBytes));
      expect(await File('$backupPath-wal').readAsBytes(), equals(walBytes));
      expect(await File('$backupPath-shm').readAsBytes(), equals(shmBytes));

      expect(await existingDatabase.exists(), isFalse);
      expect(await walFile.exists(), isFalse);
      expect(await shmFile.exists(), isFalse);
      expect(service.getDatabase(), isNull);
    });
  });
}

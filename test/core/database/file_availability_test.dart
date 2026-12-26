// cspell:disable
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../lib/core/database/database_schema.dart';
import '../../../lib/core/database/database_service.dart';
import '../../../lib/data/local/db/dao/track_dao.dart';
import '../../../lib/services/file_availability_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FileAvailabilityService classification', () {
    const service = FileAvailabilityService();

    test('existing readable file → available', () async {
      final result = await service.check(
        '/any/path.mp3',
        typeOf: (_) async => FileSystemEntityType.file,
        readable: (_) async => true,
      );
      expect(result, FileAvailability.available);
    });

    test('notFound → missing', () async {
      final result = await service.check(
        '/gone.mp3',
        typeOf: (_) async => FileSystemEntityType.notFound,
        readable: (_) async => false,
      );
      expect(result, FileAvailability.missing);
    });

    test('directory → unknown (not a playable file)', () async {
      final result = await service.check(
        '/dir',
        typeOf: (_) async => FileSystemEntityType.directory,
        readable: (_) async => false,
      );
      expect(result, FileAvailability.unknown);
    });

    test('ENOENT exception → missing', () async {
      final result = await service.check(
        '/gone.mp3',
        typeOf: (_) async => throw FileSystemException(
          'open failed',
          '/gone.mp3',
          const OSError('ENOENT', 2),
        ),
        readable: (_) async => true,
      );
      expect(result, FileAvailability.missing);
    });

    test('EACCES exception → permissionDenied (never missing)', () async {
      final result = await service.check(
        '/locked.mp3',
        typeOf: (_) async => throw FileSystemException(
          'open failed',
          '/locked.mp3',
          const OSError('EACCES', 13),
        ),
        readable: (_) async => true,
      );
      expect(result, FileAvailability.permissionDenied);
    });

    test('EPERM exception → permissionDenied', () async {
      final result = await service.check(
        '/locked.mp3',
        typeOf: (_) async => throw FileSystemException(
          'open failed',
          '/locked.mp3',
          const OSError('EPERM', 1),
        ),
        readable: (_) async => true,
      );
      expect(result, FileAvailability.permissionDenied);
    });

    test('other FS error → unknown', () async {
      final result = await service.check(
        '/weird.mp3',
        typeOf: (_) async => throw FileSystemException(
          'io error',
          '/weird.mp3',
          const OSError('EIO', 5),
        ),
        readable: (_) async => true,
      );
      expect(result, FileAvailability.unknown);
    });

    test('exists but not readable → permissionDenied', () async {
      final result = await service.check(
        '/unreadable.mp3',
        typeOf: (_) async => FileSystemEntityType.file,
        readable: (_) async => false,
      );
      expect(result, FileAvailability.permissionDenied);
    });

    test('empty path → unknown', () async {
      final result = await service.check('');
      expect(result, FileAvailability.unknown);
    });
  });

  group('Migration v4 → v5 + DAO', () {
    late Database db;
    final mudooDatabase = MudooDatabase();
    final trackDao = TrackDao();

    Map<String, Object?> trackRow(String id, String path) => {
      'id': id,
      'path': path,
      'title': 'Track $id',
      'file_hash': 'hash-$id',
      'date_added': 100,
      'date_modified': 100,
    };

    setUp(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      // Build a v4-era schema: ALL_CREATE_TABLES now includes
      // file_availability, so simulate v4 by creating then dropping it.
      db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      await db.execute('PRAGMA foreign_keys = ON');
      for (final sql in ALL_CREATE_TABLES) {
        await db.execute(sql);
      }
      for (final sql in CREATE_INDEXES) {
        await db.execute(sql);
      }
      await db.execute('ALTER TABLE tracks DROP COLUMN file_availability');
      await db.insert('tracks', trackRow('t1', '/music/a.mp3'));
      await db.insert('tracks', trackRow('t2', '/music/b.mp3'));
      mudooDatabase.setDatabaseForTesting(db);
    });

    tearDown(() async {
      await mudooDatabase.close();
    });

    test('v5 migration adds file_availability, preserves rows', () async {
      final colsBefore = await db.rawQuery('PRAGMA table_info(tracks)');
      expect(
        colsBefore.map((c) => c['name']),
        isNot(contains('file_availability')),
      );

      await mudooDatabase.migrateForTesting(db, 4);

      final colsAfter = await db.rawQuery('PRAGMA table_info(tracks)');
      expect(colsAfter.map((c) => c['name']), contains('file_availability'));

      final rows = await db.query('tracks', orderBy: 'id');
      expect(rows.length, 2);
      for (final r in rows) {
        expect(r['file_availability'], 'unknown');
        expect(r['path'], startsWith('/music/'));
      }
    });

    test(
      'setAvailability/getAvailability round-trip, non-destructive',
      () async {
        await mudooDatabase.migrateForTesting(db, 4);

        await trackDao.setAvailability('t1', FileAvailability.missing);
        await trackDao.setAvailability('t2', FileAvailability.available);

        expect(await trackDao.getAvailability('t1'), FileAvailability.missing);
        expect(
          await trackDao.getAvailability('t2'),
          FileAvailability.available,
        );
        expect(
          await trackDao.getAvailability('nope'),
          FileAvailability.unknown,
        );

        // Non-destructive: path, title, counters untouched
        final rows = await db.query('tracks', orderBy: 'id');
        expect(rows[0]['path'], '/music/a.mp3');
        expect(rows[0]['title'], 'Track t1');
        expect(rows[0]['play_count'] ?? 0, 0);
      },
    );

    test('setAvailability never deletes rows or relations', () async {
      await mudooDatabase.migrateForTesting(db, 4);
      await db.insert('playlists', {
        'id': 'pl1',
        'name': 'P',
        'type': 'manual',
        'date_created': 1,
        'date_modified': 1,
      });
      await db.insert('playlist_tracks', {
        'playlist_id': 'pl1',
        'track_id': 't1',
        'position': 0,
        'date_added': 1,
      });

      await trackDao.setAvailability('t1', FileAvailability.missing);
      await trackDao.setAvailability('t2', FileAvailability.permissionDenied);

      expect(await db.query('tracks'), hasLength(2));
      expect(await db.query('playlists'), hasLength(1));
      expect(await db.query('playlist_tracks'), hasLength(1));
    });

    test('upsert does not erase a known availability', () async {
      await mudooDatabase.migrateForTesting(db, 4);
      await trackDao.setAvailability('t1', FileAvailability.missing);

      // Simulate rescan re-insert via canonical upsert (no
      // file_availability key — TrackDao._toRow does not send it).
      await mudooDatabase.insertTrack({
        'id': 't1',
        'path': '/music/a.mp3',
        'title': 'Updated title',
        'file_hash': 'hash-t1',
        'date_added': 200,
        'date_modified': 200,
      });

      final row = await db.query('tracks', where: 'id = ?', whereArgs: ['t1']);
      expect(row.first['file_availability'], 'missing');
      expect(row.first['title'], 'Updated title');
    });
  });
}

// cspell:disable
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:mudoo/core/database/database_schema.dart';

/// Runs against the real Android sqflite plugin and a disposable database.
///
/// The tests intentionally characterize the current TEXT/FTS5 rowid defect.
/// They do not open Mudoo's production database or mutate user data.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Database database;
  late String databasePath;

  Future<void> createTablesWithoutFtsTriggers(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
    for (final sql in ALL_CREATE_TABLES) {
      if (!CREATE_TRIGGERS_FTS.contains(sql)) {
        await db.execute(sql);
      }
    }
  }

  Future<void> createFtsTriggers(Database db) async {
    for (final trigger in CREATE_TRIGGERS_FTS) {
      await db.execute(trigger);
    }
  }

  Future<void> insertTrack(
    Database db, {
    required String id,
    required String path,
  }) async {
    await db.insert('tracks', {
      'id': id,
      'path': path,
      'title': 'Probe track',
      'file_hash': 'probe-hash',
      'date_added': 1000,
      'date_modified': 1000,
    });
  }

  setUp(() async {
    final databaseDirectory = await getDatabasesPath();
    databasePath = p.join(
      databaseDirectory,
      'mudoo_sqlite_integrity_probe_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    await deleteDatabase(databasePath);
    database = await openDatabase(
      databasePath,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: createTablesWithoutFtsTriggers,
    );
  });

  tearDown(() async {
    await database.close();
    await deleteDatabase(databasePath);
  });

  group('Mudoo SQLite / FTS5 Android integrity probe', () {
    test('enables foreign keys and creates the actual FTS5 schema', () async {
      final foreignKeys = await database.rawQuery('PRAGMA foreign_keys');
      expect(foreignKeys.single.values.single, 1);

      // A successful setup means the device SQLite build accepted all three
      // FTS5 virtual tables from the production schema.
      expect(
        await database.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name LIKE '%_fts'",
        ),
        hasLength(3),
      );
      expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });

    test('characterizes nonnumeric scanner IDs rejected by tracks_fts', () async {
      await createFtsTriggers(database);

      await expectLater(
        insertTrack(
          database,
          id: '1733620000000_deadbeef01234567',
          path: '/probe/track.mp3',
        ),
        throwsA(isA<DatabaseException>()),
      );

      expect(await database.query('tracks'), isEmpty);
      expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });

    test('characterizes UUID playlist IDs rejected by playlists_fts', () async {
      await createFtsTriggers(database);

      await expectLater(
        database.insert('playlists', {
          'id': 'playlist-uuid-1234',
          'name': 'Probe playlist',
          'type': 'manual',
          'date_created': 1000,
          'date_modified': 1000,
        }),
        throwsA(isA<DatabaseException>()),
      );

      expect(await database.query('playlists'), isEmpty);
      expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });

    test('characterizes nonnumeric lyrics track IDs rejected by lyrics_fts',
        () async {
      const trackId = '1733620000000_deadbeef01234567';
      await insertTrack(
        database,
        id: trackId,
        path: '/probe/lyrics.mp3',
      );
      await database.execute(CREATE_TRIGGERS_FTS[3]);

      await expectLater(
        database.insert('lyrics', {
          'track_id': trackId,
          'plain_text': 'Probe lyrics',
        }),
        throwsA(isA<DatabaseException>()),
      );

      expect(await database.query('lyrics'), isEmpty);
      expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });

    test('verifies numeric IDs cascade and leave no foreign-key violations',
        () async {
      await createFtsTriggers(database);
      await insertTrack(
        database,
        id: '1001',
        path: '/probe/cascade.mp3',
      );
      await database.insert('playlists', {
        'id': '9001',
        'name': 'Probe playlist',
        'type': 'manual',
        'date_created': 1000,
        'date_modified': 1000,
      });
      await database.insert('playlist_tracks', {
        'playlist_id': '9001',
        'track_id': '1001',
        'position': 0,
        'date_added': 1000,
      });
      await database.insert('listening_history', {
        'track_id': '1001',
        'played_at': 1000,
        'duration_listened_ms': 30000,
      });
      await database.insert('lyrics', {
        'track_id': '1001',
        'plain_text': 'Probe lyrics',
      });

      await database.delete('tracks', where: 'id = ?', whereArgs: ['1001']);

      expect(await database.query('tracks'), isEmpty);
      expect(await database.query('playlist_tracks'), isEmpty);
      expect(await database.query('listening_history'), isEmpty);
      expect(await database.query('lyrics'), isEmpty);
      expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });

    test('rolls back cascades when a TEXT rowid FTS delete trigger fails',
        () async {
      const trackId = '1733620000000_deadbeef01234567';
      await insertTrack(
        database,
        id: trackId,
        path: '/probe/rollback.mp3',
      );
      await database.insert('playlists', {
        'id': '9002',
        'name': 'Rollback playlist',
        'type': 'manual',
        'date_created': 1000,
        'date_modified': 1000,
      });
      await database.insert('playlist_tracks', {
        'playlist_id': '9002',
        'track_id': trackId,
        'position': 0,
        'date_added': 1000,
      });
      await database.insert('listening_history', {
        'track_id': trackId,
        'played_at': 1000,
        'duration_listened_ms': 30000,
      });
      await database.insert('lyrics', {
        'track_id': trackId,
        'plain_text': 'Rollback lyrics',
      });
      await createFtsTriggers(database);

      await expectLater(
        database.transaction(
          (txn) => txn.delete('tracks', where: 'id = ?', whereArgs: [trackId]),
        ),
        throwsA(isA<DatabaseException>()),
      );

      expect(await database.query('tracks'), hasLength(1));
      expect(await database.query('playlist_tracks'), hasLength(1));
      expect(await database.query('listening_history'), hasLength(1));
      expect(await database.query('lyrics'), hasLength(1));
      expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });
  });
}

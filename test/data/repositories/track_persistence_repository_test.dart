import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mudoo/core/database/database_schema.dart';
import 'package:mudoo/data/repositories/track_persistence_repository.dart';
import 'package:mudoo/models/audio_track.dart';

void main() {
  late Directory temporaryDirectory;
  late Database database;

  setUpAll(() {
    sqfliteFfiInit();
  });

  Future<void> createPersistenceSchema(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
    await db.execute(CREATE_TABLE_TRACKS);
    await db.execute(CREATE_TABLE_PLAYLISTS);
    await db.execute(CREATE_TABLE_PLAYLIST_TRACKS);
    await db.execute(CREATE_TABLE_LISTENING_HISTORY);
  }

  Future<AudioTrack> makeTrack({
    required String id,
    required String fileName,
    String title = 'Scanner title',
    List<int> bytes = const [1, 2, 3, 4, 5],
  }) async {
    final file = File('${temporaryDirectory.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return AudioTrack(
      id: id,
      path: file.path,
      title: title,
      artist: 'Test artist',
      album: 'Test album',
      durationMs: 180000,
      genre: 'Test genre',
      composer: 'Test composer',
      year: 2024,
      trackNumber: 1,
      bitrate: 320,
      sampleRate: 44100,
      fileSize: bytes.length,
      hasEmbeddedArt: true,
    );
  }

  TrackPersistenceRepository repository() {
    return TrackPersistenceRepository(
      databaseProvider: () async => database,
    );
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'mudoo_track_persistence_',
    );
    database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await createPersistenceSchema(database);
  });

  tearDown(() async {
    await database.close();
    await temporaryDirectory.delete(recursive: true);
  });

  group('TrackPersistenceRepository', () {
    test('preserves playlist and history relations when a path is re-indexed',
        () async {
      final original = await makeTrack(
        id: '1001',
        fileName: 'relation.mp3',
        title: 'Original title',
      );
      await repository().upsertAll([original]);

      final now = DateTime.now().millisecondsSinceEpoch;
      await database.insert('playlists', {
        'id': '9001',
        'name': 'Test playlist',
        'type': 'manual',
        'date_created': now,
        'date_modified': now,
      });
      await database.insert('playlist_tracks', {
        'playlist_id': '9001',
        'track_id': '1001',
        'position': 0,
        'date_added': now,
      });
      await database.insert('listening_history', {
        'track_id': '1001',
        'played_at': now,
        'duration_listened_ms': 45000,
      });

      // Simulate a scanner ID changing between runs for the same path.
      final rescanned = original.copyWith(
        id: '1002',
        title: 'Updated scanner title',
      );
      final result = await repository().upsertAll([rescanned]);

      expect(result.inserted, 0);
      expect(result.updated, 1);

      final tracks = await database.query(
        'tracks',
        where: 'path = ?',
        whereArgs: [original.path],
      );
      expect(tracks, hasLength(1));
      expect(tracks.single['id'], '1001');
      expect(tracks.single['title'], 'Updated scanner title');

      final playlistLinks = await database.query(
        'playlist_tracks',
        where: 'playlist_id = ?',
        whereArgs: ['9001'],
      );
      expect(playlistLinks, hasLength(1));
      expect(playlistLinks.single['track_id'], '1001');

      final history = await database.query(
        'listening_history',
        where: 'track_id = ?',
        whereArgs: ['1001'],
      );
      expect(history, hasLength(1));

      expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });

    test('rolls back the entire batch when a later insert violates a constraint',
        () async {
      await database.execute('''
        CREATE TRIGGER reject_test_track
        BEFORE INSERT ON tracks
        WHEN NEW.title = 'Reject this row'
        BEGIN
          SELECT RAISE(ABORT, 'forced persistence test failure');
        END
      ''');

      final valid = await makeTrack(
        id: '2001',
        fileName: 'valid.mp3',
        title: 'Valid row',
      );
      final invalid = await makeTrack(
        id: '2002',
        fileName: 'invalid.mp3',
        title: 'Reject this row',
      );

      await expectLater(
        repository().upsertAll([valid, invalid]),
        throwsA(isA<DatabaseException>()),
      );

      expect(await database.query('tracks'), isEmpty);
      expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });

    test('is idempotent and preserves user-owned fields and date_added',
        () async {
      final track = await makeTrack(
        id: '3001',
        fileName: 'idempotent.mp3',
      );
      await repository().upsertAll([track]);

      final before = (await database.query(
        'tracks',
        where: 'id = ?',
        whereArgs: ['3001'],
      )).single;
      final originalDateAdded = before['date_added'];

      await database.update(
        'tracks',
        {
          'title': 'User-edited title',
          'has_user_edits': 1,
          'play_count': 7,
          'skip_count': 2,
          'last_played': 123456,
          'is_favorite': 1,
          'rating': 5,
          'mood': 'calm',
          'tempo': 92.5,
          'energy': 0.25,
        },
        where: 'id = ?',
        whereArgs: ['3001'],
      );

      final rescanned = track.copyWith(title: 'New scanner title');
      await repository().upsertAll([rescanned]);
      await repository().upsertAll([rescanned]);

      final rows = await database.query(
        'tracks',
        where: 'path = ?',
        whereArgs: [track.path],
      );
      expect(rows, hasLength(1));

      final stored = rows.single;
      expect(stored['id'], '3001');
      expect(stored['date_added'], originalDateAdded);
      expect(stored['title'], 'User-edited title');
      expect(stored['play_count'], 7);
      expect(stored['skip_count'], 2);
      expect(stored['last_played'], 123456);
      expect(stored['is_favorite'], 1);
      expect(stored['rating'], 5);
      expect(stored['mood'], 'calm');
      expect(stored['tempo'], 92.5);
      expect(stored['energy'], 0.25);
      expect(stored['file_hash'], isA<String>());
      expect((stored['file_hash'] as String).length, 64);
    });

    test('restores tracks and relations after closing and reopening the file',
        () async {
      await database.close();

      final databasePath = '${temporaryDirectory.path}/restart_test.db';
      database = await databaseFactoryFfi.openDatabase(databasePath);
      await createPersistenceSchema(database);

      final track = await makeTrack(
        id: '4001',
        fileName: 'restart.mp3',
        title: 'Persistent track',
      );
      await repository().upsertAll([track]);

      final now = DateTime.now().millisecondsSinceEpoch;
      await database.insert('playlists', {
        'id': '9401',
        'name': 'Persistent playlist',
        'type': 'manual',
        'date_created': now,
        'date_modified': now,
      });
      await database.insert('playlist_tracks', {
        'playlist_id': '9401',
        'track_id': '4001',
        'position': 0,
        'date_added': now,
      });
      await database.insert('listening_history', {
        'track_id': '4001',
        'played_at': now,
        'duration_listened_ms': 60000,
      });

      await database.close();
      database = await databaseFactoryFfi.openDatabase(databasePath);
      await database.execute('PRAGMA foreign_keys = ON');

      expect(
        (await database.query('tracks', where: 'id = ?', whereArgs: ['4001']))
            .single['title'],
        'Persistent track',
      );
      expect(
        await database.query(
          'playlist_tracks',
          where: 'track_id = ?',
          whereArgs: ['4001'],
        ),
        hasLength(1),
      );
      expect(
        await database.query(
          'listening_history',
          where: 'track_id = ?',
          whereArgs: ['4001'],
        ),
        hasLength(1),
      );
      expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });
  });
}

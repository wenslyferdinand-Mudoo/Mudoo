import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mudoo/core/database/database_schema.dart';
import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/core/services/playlist_service.dart';
import 'package:mudoo/data/local/db/dao/playlist_dao.dart';
import 'package:mudoo/data/local/db/dao/track_dao.dart';
import 'package:mudoo/features/playlist/repositories/playlist_repository.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/models/playlist_model.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('MudooDatabase — real SQLite (sqflite_common_ffi)', () {
    late Database db;
    late MudooDatabase service;

    setUp(() async {
      db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: MEDIA_LIBRARY_DB_VERSION,
          onConfigure: (database) async {
            await database.execute('PRAGMA foreign_keys = ON');
          },
          onCreate: (database, version) async {
            for (final statement in ALL_CREATE_TABLES) {
              await database.execute(statement);
            }
          },
        ),
      );
      service = MudooDatabase.internal()..setDatabaseForTesting(db);
    });

    tearDown(() async {
      await service.close();
    });

    test(
      'new database creates FTS5 tables and synchronization triggers',
      () async {
        final tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type IN ('table', 'trigger')",
        );
        final names = tables.map((row) => row['name']).toSet();
        expect(
          names,
          containsAll([
            'tracks_fts',
            'lyrics_fts',
            'playlists_fts',
            'tracks_ai',
            'lyrics_ai',
            'playlists_ai',
          ]),
        );
      },
    );

    test(
      'FTS5 indexes and searches TEXT ids without numeric coercion',
      () async {
        const trackId = 'track:uuid:9f6a2c';
        const playlistId = 'playlist:uuid:aurora-mix';
        await db.insert('tracks', _track(trackId, title: 'Aurora Signals'));
        await db.insert('playlists', {
          'id': playlistId,
          'name': 'Aurora Mix',
          'type': 'manual',
          'date_created': 1,
          'date_modified': 1,
        });
        await db.insert('lyrics', {
          'track_id': trackId,
          'plain_text': 'Aurora lyrics stay searchable',
        });

        final indexed = await db.rawQuery(
          'SELECT t.id FROM tracks t '
          'JOIN tracks_fts fts ON fts.rowid = t.rowid '
          'WHERE tracks_fts MATCH ?',
          ['Aurora*'],
        );
        expect(indexed.single['id'], trackId);
        expect(
          (await service.searchPlaylists('Aurora')).single['id'],
          playlistId,
        );
        expect(
          (await service.searchLyrics('Aurora')).single['track_id'],
          trackId,
        );

        final found = await service.searchTracks('Aurora');
        expect(found, hasLength(1));
        expect(found.single['id'], trackId);

        await db.update(
          'tracks',
          {'title': 'Nebula Signals'},
          where: 'id = ?',
          whereArgs: [trackId],
        );
        expect(await service.searchTracks('Aurora'), isEmpty);
        expect((await service.searchTracks('Nebula')).single['id'], trackId);

        await db.delete('tracks', where: 'id = ?', whereArgs: [trackId]);
        expect(await service.searchTracks('Nebula'), isEmpty);
      },
    );

    test('upsert updates a track without cascading child rows', () async {
      const trackId = 'track:uuid:upsert-01';
      const playlistId = 'playlist:uuid:mix-01';

      await db.insert('tracks', _track(trackId, title: 'Before Update'));
      await db.insert('playlists', {
        'id': playlistId,
        'name': 'Preserved Mix',
        'type': 'manual',
        'date_created': 1,
        'date_modified': 1,
      });
      await db.insert('playlist_tracks', {
        'playlist_id': playlistId,
        'track_id': trackId,
        'position': 0,
        'date_added': 1,
      });
      await db.insert('listening_history', {
        'track_id': trackId,
        'played_at': 2,
        'duration_listened_ms': 15000,
      });
      await db.insert('lyrics', {
        'track_id': trackId,
        'plain_text': 'Preserve these lyrics',
      });

      await service.upsertTrack({
        'id': trackId,
        'title': 'After Update',
        'is_favorite': 1,
      });
      await service.upsertPlaylist({
        'id': playlistId,
        'name': 'Preserved Mix Updated',
      });

      expect((await service.getTrack(trackId))?['title'], 'After Update');
      expect(
        (await service.searchPlaylists('Updated')).single['id'],
        playlistId,
      );
      expect(
        await _count(
          db,
          'SELECT COUNT(*) FROM playlist_tracks WHERE track_id = ?',
          [trackId],
        ),
        1,
      );
      expect(
        await _count(
          db,
          'SELECT COUNT(*) FROM listening_history WHERE track_id = ?',
          [trackId],
        ),
        1,
      );
      expect(
        await _count(db, 'SELECT COUNT(*) FROM lyrics WHERE track_id = ?', [
          trackId,
        ]),
        1,
      );
    });

    test(
      'v2 to v3 migration rebuilds FTS indexes and preserves source rows',
      () async {
        await service.close();
        db = await _openVersionTwoDatabase();
        service = MudooDatabase.internal()..setDatabaseForTesting(db);

        const trackId = 'legacy:track:not-a-number';
        await db.insert('tracks', _track(trackId, title: 'Legacy Aurora'));
        const playlistId = 'legacy:playlist:not-a-number';
        await db.insert('playlists', {
          'id': playlistId,
          'name': 'Legacy Aurora Mix',
          'type': 'manual',
          'date_created': 1,
          'date_modified': 1,
        });
        await db.insert('lyrics', {
          'track_id': trackId,
          'plain_text': 'Legacy Aurora lyric text',
        });
        await db.insert('listening_history', {
          'track_id': trackId,
          'played_at': 3,
          'duration_listened_ms': 42000,
        });
        await db.transaction(
          (txn) => service.upgradeForTesting(txn, oldVersion: 2, newVersion: 3),
        );

        expect((await service.getTrack(trackId))?['title'], 'Legacy Aurora');
        final found = await service.searchTracks('Legacy');
        expect(found, hasLength(1));
        expect(found.single['id'], trackId);
        expect(
          (await service.searchPlaylists('Legacy')).single['id'],
          playlistId,
        );
        expect(
          (await service.searchLyrics('Legacy')).single['track_id'],
          trackId,
        );
        expect(await _count(db, 'SELECT COUNT(*) FROM tracks'), 1);
        // Historical rows are preserved through the FTS rebuild.
        expect(
          await _count(
            db,
            'SELECT COUNT(*) FROM listening_history WHERE track_id = ?',
            [trackId],
          ),
          1,
        );
      },
    );

    test(
      'failed v3 migration rolls back and keeps the database readable',
      () async {
        await service.close();
        db = await _openVersionTwoDatabase();
        service = MudooDatabase.internal()..setDatabaseForTesting(db);

        const trackId = 'legacy:track:rollback';
        await db.insert('tracks', _track(trackId, title: 'Rollback Aurora'));

        await expectLater(
          db.transaction((txn) async {
            await service.upgradeForTesting(txn, oldVersion: 2, newVersion: 3);
            throw StateError('simulated migration failure');
          }),
          throwsStateError,
        );

        // The transaction rolled back: source rows are still readable and the
        // relational layer is intact even if the old FTS index remains stale.
        expect((await service.getTrack(trackId))?['title'], 'Rollback Aurora');
        expect(await _count(db, 'SELECT COUNT(*) FROM tracks'), 1);
      },
    );

    test('searches fall back to LIKE when FTS5 tables are missing', () async {
      const trackId = 'track:uuid:no-fts';
      await db.insert('tracks', _track(trackId, title: 'Fallback Aurora'));
      await db.execute('DROP TABLE tracks_fts');
      await db.execute('DROP TRIGGER tracks_ai');

      final found = await service.searchTracks('Fallback');
      expect(found.single['id'], trackId);
    });
  });

  group('Smart playlist regeneration — no cascade wipe', () {
    late Database db;

    setUp(() async {
      db = await _openFreshDatabase();
      // PlaylistService uses the MudooDatabase singleton — inject the test DB.
      MudooDatabase().setDatabaseForTesting(db);
    });

    tearDown(() async {
      await MudooDatabase().close();
    });

    test(
      'regeneration keeps member rows and preserves id/date_created',
      () async {
        final t1 = _track('t1', title: 'Fav One')..['is_favorite'] = 1;
        final t2 = _track('t2', title: 'Fav Two')..['is_favorite'] = 1;
        await db.insert('tracks', t1);
        await db.insert('tracks', t2);

        await PlaylistService.refreshSmartPlaylist(
          'sp:fav',
          SmartPlaylistType.favorites,
        );
        expect(
          await _count(
            db,
            'SELECT COUNT(*) FROM playlist_tracks WHERE playlist_id = ?',
            ['sp:fav'],
          ),
          2,
        );
        final created = (await db.query(
          'playlists',
          where: 'id = ?',
          whereArgs: ['sp:fav'],
        )).single['date_created'];

        // Second regeneration: REPLACE used to wipe the fresh member rows.
        await PlaylistService.refreshSmartPlaylist(
          'sp:fav',
          SmartPlaylistType.favorites,
        );
        expect(
          await _count(
            db,
            'SELECT COUNT(*) FROM playlist_tracks WHERE playlist_id = ?',
            ['sp:fav'],
          ),
          2,
        );
        final row = (await db.query(
          'playlists',
          where: 'id = ?',
          whereArgs: ['sp:fav'],
        )).single;
        expect(row['id'], 'sp:fav');
        expect(row['date_created'], created);
      },
    );

    test('regeneration removes stale members and keeps current ones', () async {
      final t1 = _track('t1', title: 'Keep')..['is_favorite'] = 1;
      final t2 = _track('t2', title: 'Drop')..['is_favorite'] = 1;
      await db.insert('tracks', t1);
      await db.insert('tracks', t2);

      await PlaylistService.refreshSmartPlaylist(
        'sp:fav',
        SmartPlaylistType.favorites,
      );
      await db.update(
        'tracks',
        {'is_favorite': 0},
        where: 'id = ?',
        whereArgs: ['t2'],
      );
      await PlaylistService.refreshSmartPlaylist(
        'sp:fav',
        SmartPlaylistType.favorites,
      );

      final members = await db.query(
        'playlist_tracks',
        where: 'playlist_id = ?',
        whereArgs: ['sp:fav'],
      );
      expect(members.single['track_id'], 't1');
    });

    test(
      'intermediate failure rolls back and preserves existing members',
      () async {
        await db.insert('tracks', _track('t1', title: 'RB'));
        await db.insert('playlists', {
          'id': 'sp:rb',
          'name': 'Rollback Mix',
          'type': 'favorites',
          'date_created': 1,
          'date_modified': 1,
        });
        await db.insert('playlist_tracks', {
          'playlist_id': 'sp:rb',
          'track_id': 't1',
          'position': 0,
          'date_added': 1,
        });

        await expectLater(
          db.transaction((txn) async {
            await txn.delete(
              'playlist_tracks',
              where: 'playlist_id = ?',
              whereArgs: ['sp:rb'],
            );
            throw StateError('simulated refresh failure');
          }),
          throwsStateError,
        );

        expect(
          await _count(
            db,
            'SELECT COUNT(*) FROM playlist_tracks WHERE playlist_id = ?',
            ['sp:rb'],
          ),
          1,
        );
        expect(
          (await db.query(
            'playlists',
            where: 'id = ?',
            whereArgs: ['sp:rb'],
          )).single['name'],
          'Rollback Mix',
        );
      },
    );

    test(
      'PlaylistRepository.insert is non-destructive on existing ids',
      () async {
        await db.insert('tracks', _track('t1', title: 'T'));
        await db.insert('playlists', {
          'id': 'p1',
          'name': 'Repo Mix',
          'type': 'manual',
          'date_created': 1,
          'date_modified': 1,
        });
        await db.insert('playlist_tracks', {
          'playlist_id': 'p1',
          'track_id': 't1',
          'position': 0,
          'date_added': 1,
        });

        final repo = PlaylistRepository(
          db: MudooDatabase.internal()..setDatabaseForTesting(db),
        );
        await repo.insert(
          Playlist(
            id: 'p1',
            name: 'Repo Mix Renamed',
            createdAt: DateTime.fromMillisecondsSinceEpoch(1),
            updatedAt: DateTime.now(),
          ),
        );

        expect(
          (await db.query(
            'playlists',
            where: 'id = ?',
            whereArgs: ['p1'],
          )).single['name'],
          'Repo Mix Renamed',
        );
        expect(
          await _count(
            db,
            'SELECT COUNT(*) FROM playlist_tracks WHERE playlist_id = ?',
            ['p1'],
          ),
          1,
        );
      },
    );

    test(
      'real refreshSmartPlaylist rolls back a mid-loop failure and '
      'preserves members, id and date_created',
      () async {
        await db.insert('tracks', _track('m1', title: 'Existing Member'));
        await db.insert(
          'tracks',
          _track('fresh-ok', title: 'Fresh')..['is_favorite'] = 1,
        );
        await db.insert(
          'tracks',
          _track('poison', title: 'Poison')..['is_favorite'] = 1,
        );
        await db.insert('playlists', {
          'id': 'sp:rb-real',
          'name': 'Original Name',
          'type': 'favorites',
          'date_created': 7,
          'date_modified': 7,
        });
        await db.insert('playlist_tracks', {
          'playlist_id': 'sp:rb-real',
          'track_id': 'm1',
          'position': 0,
          'date_added': 1,
        });

        // Inject a real SQLite failure inside the service's own member
        // rewrite loop: this is the actual refreshSmartPlaylist code path,
        // not a synthetic transaction.
        await db.execute('''
          CREATE TRIGGER fail_member_insert BEFORE INSERT ON playlist_tracks
          WHEN NEW.track_id = 'poison'
          BEGIN SELECT RAISE(ABORT, 'injected member-insert failure'); END;
        ''');

        await expectLater(
          PlaylistService.refreshSmartPlaylist(
            'sp:rb-real',
            SmartPlaylistType.favorites,
          ),
          throwsA(anything),
        );

        // Everything rolled back: the original member association is intact
        // and the parent row kept its original name/date_created.
        final members = await db.query(
          'playlist_tracks',
          where: 'playlist_id = ?',
          whereArgs: ['sp:rb-real'],
        );
        expect(members.single['track_id'], 'm1');
        final parent = (await db.query(
          'playlists',
          where: 'id = ?',
          whereArgs: ['sp:rb-real'],
        )).single;
        expect(parent['name'], 'Original Name');
        expect(parent['type'], 'favorites');
        expect(parent['date_created'], 7);
      },
    );

    test(
      'every SmartPlaylistType maps to a schema-valid playlists.type value',
      () async {
        const allowed = {
          'manual',
          'smart',
          'favorites',
          'recently_played',
          'recently_added',
          'most_played',
          'discover',
        };
        for (final type in SmartPlaylistType.values) {
          final id = 'sp:${type.name}';
          await PlaylistService.refreshSmartPlaylist(id, type);
          final row = (await db.query(
            'playlists',
            where: 'id = ?',
            whereArgs: [id],
          )).single;
          expect(
            row['type'],
            isIn(allowed),
            reason: '${type.name} must satisfy the CHECK constraint',
          );
        }
      },
    );
  });

  group('DAO layer — real schema', () {
    late Database db;
    late Directory tmpDir;

    setUp(() async {
      db = await _openFreshDatabase();
      MudooDatabase().setDatabaseForTesting(db);
      tmpDir = await Directory.systemTemp.createTemp('mudoo_dao_test');
    });

    tearDown(() async {
      await MudooDatabase().close();
      if (tmpDir.existsSync()) await tmpDir.delete(recursive: true);
    });

    test('TrackDao.insertTrack writes schema-aligned columns', () async {
      final file = File('${tmpDir.path}/song.mp3');
      await file.writeAsBytes([1, 2, 3, 4]);

      await TrackDao().insertTrack(
        AudioTrack(
          id: 'dao:t1',
          path: file.path,
          title: 'Dao Song',
          artist: 'Dao Artist',
          album: 'Dao Album',
          durationMs: 1000,
          albumArtPath: '/art/cover.png',
          genre: 'Jazz',
        ),
      );

      final row = (await db.query(
        'tracks',
        where: 'id = ?',
        whereArgs: ['dao:t1'],
      )).single;
      expect(row['file_hash'], md5.convert(await file.readAsBytes()).toString());
      expect(row['cover_art_path'], '/art/cover.png');
      expect(row['file_size'], 4);
      expect(row['format'], 'mp3');
      expect(row['date_added'], isNotNull);
      expect(row['date_modified'], isNotNull);

      final read = await TrackDao().getById('dao:t1');
      expect(read?.title, 'Dao Song');
      expect(read?.albumArtPath, '/art/cover.png');
    });

    test('TrackDao upsert preserves date_added on updates', () async {
      await TrackDao().insertTrack(
        AudioTrack(
          id: 'dao:t2',
          path: '${tmpDir.path}/missing.mp3',
          title: 'V1',
          durationMs: 1000,
        ),
      );
      await db.update(
        'tracks',
        {'date_added': 424242},
        where: 'id = ?',
        whereArgs: ['dao:t2'],
      );

      await TrackDao().insertTrack(
        AudioTrack(
          id: 'dao:t2',
          path: '${tmpDir.path}/missing.mp3',
          title: 'V2',
          durationMs: 2000,
        ),
      );

      final row = (await db.query(
        'tracks',
        where: 'id = ?',
        whereArgs: ['dao:t2'],
      )).single;
      expect(row['title'], 'V2');
      expect(row['date_added'], 424242);
    });

    test('TrackDao surfaces SQLite errors instead of swallowing them', () async {
      await db.insert('tracks', _track('a', title: 'A'));
      await expectLater(
        TrackDao().insertTrack(
          AudioTrack(
            id: 'b',
            path: '/music/a.mp3', // duplicate UNIQUE(path)
            title: 'B',
            durationMs: 1,
          ),
        ),
        throwsA(anything),
      );
    });

    test('tracks schema enforces NOT NULL on file_hash', () async {
      await expectLater(
        db.insert('tracks', {'id': 'x', 'path': '/x.mp3', 'title': 'x'}),
        throwsA(anything),
      );
    });

    test('PlaylistDao upsert writes schema columns and keeps date_created', () async {
      final dao = PlaylistDao();
      await dao.upsertPlaylist(
        Playlist(
          id: 'p:dao',
          name: 'DAO Mix',
          type: PlaylistType.smart,
          coverUrl: '/covers/dao.png',
          createdAt: DateTime.fromMillisecondsSinceEpoch(1000),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(2000),
        ),
      );

      var row = (await dao.getRawById('p:dao'))!;
      expect(row['type'], 'smart');
      expect(row['cover_art_path'], '/covers/dao.png');
      expect(row['date_created'], 1000);

      await db.update(
        'playlists',
        {'date_created': 777},
        where: 'id = ?',
        whereArgs: ['p:dao'],
      );
      await dao.upsertPlaylist(
        Playlist(
          id: 'p:dao',
          name: 'DAO Mix Renamed',
          type: PlaylistType.smart,
          createdAt: DateTime.fromMillisecondsSinceEpoch(9000),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(9000),
        ),
      );

      row = (await dao.getRawById('p:dao'))!;
      expect(row['name'], 'DAO Mix Renamed');
      expect(row['date_created'], 777);
    });

    test('PlaylistDao pivot links carry date_added and enforce foreign keys', () async {
      final dao = PlaylistDao();
      await db.insert('tracks', _track('t1', title: 'T'));
      await db.insert('playlists', {
        'id': 'p1',
        'name': 'P',
        'type': 'manual',
        'date_created': 1,
        'date_modified': 1,
      });

      await dao.addTrackLink(
        'p1',
        AudioTrack(id: 't1', path: '/music/t1.mp3', title: 'T', durationMs: 1),
        0,
      );
      final link = (await db.query(
        'playlist_tracks',
        where: 'playlist_id = ?',
        whereArgs: ['p1'],
      )).single;
      expect(link['date_added'], isNotNull);
      expect(link['position'], 0);

      await expectLater(
        dao.addTrackLink(
          'ghost-playlist',
          AudioTrack(id: 't1', path: '/music/t1.mp3', title: 'T', durationMs: 1),
          0,
        ),
        throwsA(anything),
      );

      await dao.removeTrackLink('p1', 't1');
      expect(
        await _count(
          db,
          'SELECT COUNT(*) FROM playlist_tracks WHERE playlist_id = ?',
          ['p1'],
        ),
        0,
      );
    });
  });
}

Future<Database> _openFreshDatabase() => databaseFactoryFfi.openDatabase(
  inMemoryDatabasePath,
  options: OpenDatabaseOptions(
    version: MEDIA_LIBRARY_DB_VERSION,
    onConfigure: (database) async {
      await database.execute('PRAGMA foreign_keys = ON');
    },
    onCreate: (database, version) async {
      for (final statement in ALL_CREATE_TABLES) {
        await database.execute(statement);
      }
    },
  ),
);

Map<String, Object?> _track(String id, {required String title}) => {
  'id': id,
  'path': '/music/$id.mp3',
  'title': title,
  'artist': 'Mudoo Test Artist',
  'album': 'Mudoo Test Album',
  'duration_ms': 180000,
  'file_hash': 'sha256-$id',
  'date_added': 1,
  'date_modified': 1,
};

Future<Database> _openVersionTwoDatabase() async {
  final database = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    ),
  );

  for (final statement in ALL_CREATE_TABLES) {
    final normalized = statement.trimLeft();
    if (normalized.startsWith('CREATE VIRTUAL TABLE') ||
        normalized.startsWith('CREATE TRIGGER')) {
      continue;
    }
    await database.execute(statement);
  }

  await database.execute('''
    CREATE VIRTUAL TABLE tracks_fts USING fts5(
      title, artist, album, genre, composer,
      content=tracks, content_rowid=id
    )
  ''');
  await database.execute('''
    CREATE VIRTUAL TABLE lyrics_fts USING fts5(
      plain_text, content=lyrics, content_rowid=track_id
    )
  ''');
  await database.execute('''
    CREATE VIRTUAL TABLE playlists_fts USING fts5(
      name, description, content=playlists, content_rowid=id
    )
  ''');

  return database;
}

Future<int> _count(
  DatabaseExecutor database,
  String sql, [
  List<Object?>? arguments,
]) async {
  final rows = await database.rawQuery(sql, arguments);
  return rows.single.values.single as int;
}

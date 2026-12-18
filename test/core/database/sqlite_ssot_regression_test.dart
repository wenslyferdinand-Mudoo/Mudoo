// cspell:disable
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../lib/core/database/database_schema.dart';
import '../../../lib/core/database/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Database db;
  final mudooDatabase = MudooDatabase();

  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await db.execute('PRAGMA foreign_keys = ON');
    for (final sql in ALL_CREATE_TABLES) {
      await db.execute(sql);
    }
    for (final sql in CREATE_INDEXES) {
      await db.execute(sql);
    }
    mudooDatabase.setDatabaseForTesting(db);
  });

  tearDown(() async {
    await mudooDatabase.close();
  });

  Map<String, Object?> trackRow({
    required String id,
    required String path,
    String title = 'Initial title',
  }) => {
    'id': id,
    'path': path,
    'title': title,
    'artist': 'Test artist',
    'album': 'Test album',
    'genre': 'Test genre',
    'file_hash': 'hash-$id',
    'date_added': 100,
    'date_modified': 100,
  };

  test('TEXT track ids are indexed by SQLite integer rowid in FTS5', () async {
    const trackId = 'track-uuid-8f3a';
    await mudooDatabase.insertTrack(
      trackRow(id: trackId, path: '/music/uuid-track.mp3'),
    );
    await db.insert('lyrics', {
      'track_id': trackId,
      'plain_text': 'midnight river',
    });
    await db.insert('playlists', {
      'id': 'playlist-uuid-4c1d',
      'name': 'Night collection',
      'description': 'Quiet songs',
      'type': 'manual',
      'date_created': 100,
      'date_modified': 100,
    });

    final trackMatches = await db.rawQuery(
      'SELECT t.id FROM tracks t '
      'JOIN tracks_fts fts ON t.rowid = fts.rowid '
      'WHERE tracks_fts MATCH ?',
      ['Initial*'],
    );
    final lyricMatches = await db.rawQuery(
      'SELECT l.track_id FROM lyrics l '
      'JOIN lyrics_fts fts ON l.id = fts.rowid '
      'WHERE lyrics_fts MATCH ?',
      ['midnight*'],
    );
    final playlistMatches = await db.rawQuery(
      'SELECT p.id FROM playlists p '
      'JOIN playlists_fts fts ON p.rowid = fts.rowid '
      'WHERE playlists_fts MATCH ?',
      ['Night*'],
    );

    expect(trackMatches.single['id'], trackId);
    expect(lyricMatches.single['track_id'], trackId);
    expect(playlistMatches.single['id'], 'playlist-uuid-4c1d');
  });

  test('updating a track preserves dependent rows and foreign-key links', () async {
    const trackId = 'track-uuid-preserve';
    final originalTrack = trackRow(
      id: trackId,
      path: '/music/preserve.mp3',
    )..['file_hash'] = 'actual-content-digest';
    await mudooDatabase.insertTrack(originalTrack);
    await db.insert('playlists', {
      'id': 'playlist-preserve',
      'name': 'Preserved playlist',
      'type': 'manual',
      'date_created': 100,
      'date_modified': 100,
    });
    await db.insert('playlist_tracks', {
      'playlist_id': 'playlist-preserve',
      'track_id': trackId,
      'position': 0,
      'date_added': 100,
    });
    await db.insert('lyrics', {
      'track_id': trackId,
      'plain_text': 'preserve these lyrics',
    });
    await db.insert('listening_history', {
      'track_id': trackId,
      'played_at': 100,
      'duration_listened_ms': 5000,
    });

    await mudooDatabase.insertTrack(
      {
        ...trackRow(
          id: trackId,
          path: '/music/preserve.mp3',
          title: 'Updated title',
        ),
        'file_hash': '',
        'date_added': 200,
      },
    );

    final updatedTrack = (await db.query('tracks')).single;
    expect(updatedTrack['title'], 'Updated title');
    expect(updatedTrack['file_hash'], 'actual-content-digest');
    expect(updatedTrack['date_added'], 100);
    expect(await db.rawQuery('SELECT * FROM playlist_tracks'), hasLength(1));
    expect(await db.rawQuery('SELECT * FROM lyrics'), hasLength(1));
    expect(await db.rawQuery('SELECT * FROM listening_history'), hasLength(1));
  });

  test('a path collision with a different id is rejected without data loss', () async {
    await mudooDatabase.insertTrack(
      trackRow(id: 'track-original', path: '/music/shared.mp3'),
    );

    await expectLater(
      mudooDatabase.insertTrack(
        trackRow(id: 'track-impostor', path: '/music/shared.mp3'),
      ),
      throwsA(isA<StateError>()),
    );

    final rows = await db.query('tracks', orderBy: 'id');
    expect(rows, hasLength(1));
    expect(rows.single['id'], 'track-original');
  });

  test('v1 to current migration preserves data and rebuilds FTS5', () async {
    final legacy = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    await legacy.execute('''
      CREATE TABLE tracks (
        id TEXT PRIMARY KEY,
        path TEXT UNIQUE NOT NULL,
        title TEXT NOT NULL,
        artist TEXT,
        album TEXT,
        genre TEXT,
        file_hash TEXT NOT NULL,
        date_added INTEGER NOT NULL,
        date_modified INTEGER NOT NULL,
        last_played INTEGER,
        play_count INTEGER DEFAULT 0,
        is_favorite INTEGER DEFAULT 0,
        fingerprint TEXT
      )
    ''');
    await legacy.execute('''
      CREATE TABLE lyrics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        track_id TEXT NOT NULL UNIQUE,
        plain_text TEXT
      )
    ''');
    await legacy.execute('''
      CREATE TABLE playlists (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        type TEXT NOT NULL,
        date_created INTEGER NOT NULL,
        date_modified INTEGER NOT NULL
      )
    ''');
    await legacy.execute('''
      CREATE TABLE playlist_tracks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        playlist_id TEXT NOT NULL,
        track_id TEXT NOT NULL,
        position INTEGER NOT NULL,
        date_added INTEGER NOT NULL
      )
    ''');
    await legacy.execute('''
      CREATE TABLE listening_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        track_id TEXT NOT NULL,
        played_at INTEGER NOT NULL,
        duration_listened_ms INTEGER NOT NULL
      )
    ''');
    await legacy.insert('tracks', trackRow(
      id: 'legacy-track-uuid',
      path: '/legacy/track.mp3',
      title: 'Legacy midnight',
    ));
    await legacy.insert('lyrics', {
      'track_id': 'legacy-track-uuid',
      'plain_text': 'legacy lyric phrase',
    });
    await legacy.insert('playlists', {
      'id': 'legacy-playlist-uuid',
      'name': 'Legacy collection',
      'description': 'Migrated playlist',
      'type': 'manual',
      'date_created': 100,
      'date_modified': 100,
    });

    try {
      await mudooDatabase.migrateForTesting(legacy, 1);

      expect(await legacy.rawQuery('SELECT id FROM tracks'),
          hasLength(1));
      expect(await legacy.rawQuery('SELECT track_id FROM lyrics'),
          hasLength(1));
      expect(await legacy.rawQuery('SELECT id FROM playlists'),
          hasLength(1));

      final matches = await legacy.rawQuery(
        'SELECT t.id FROM tracks t '
        'JOIN tracks_fts fts ON t.rowid = fts.rowid '
        'WHERE tracks_fts MATCH ?',
        ['midnight*'],
      );
      expect(matches.single['id'], 'legacy-track-uuid');

      final columns = await legacy.rawQuery('PRAGMA table_info(tracks)');
      expect(columns.map((row) => row['name']), contains('composer'));
    } finally {
      await legacy.close();
    }
  });
  test('playlist insertion and statistics update are atomic and consistent', () async {
    await mudooDatabase.insertTrack(
      trackRow(id: 'playlist-track-uuid', path: '/music/playlist.mp3'),
    );
    final playlistId = await mudooDatabase.createPlaylist(
      name: 'Atomic playlist',
    );

    await mudooDatabase.addTrackToPlaylist(
      playlistId,
      'playlist-track-uuid',
    );
    await mudooDatabase.addTrackToPlaylist(
      playlistId,
      'playlist-track-uuid',
      position: 5,
    );

    final playlist = (await db.query(
      'playlists',
      where: 'id = ?',
      whereArgs: [playlistId],
    )).single;
    expect(playlist['track_count'], 1);
    expect(playlist['duration_ms'], 0);
    expect(await db.rawQuery(
      'SELECT * FROM playlist_tracks WHERE playlist_id = ?',
      [playlistId],
    ), hasLength(1));
  });

  test('FTS query syntax is treated as user text', () async {
    await mudooDatabase.insertTrack(
      trackRow(
        id: 'fts-safe-uuid',
        path: '/music/fts-safe.mp3',
        title: 'alpha beta song',
      ),
    );

    await expectLater(
      mudooDatabase.searchTracks('alpha" OR *'),
      completes,
    );
  });

}

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mudoo/core/database/database_schema.dart';

void main() {
  late Database database;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await database.execute(CREATE_TABLE_TRACKS);
    await database.execute(CREATE_TABLE_PLAYLISTS);
    await database.execute(CREATE_TABLE_LYRICS);
    await database.execute(CREATE_FTS_INDEX_TRACKS);
    await database.execute(CREATE_FTS_INDEX_PLAYLISTS);
    await database.execute(CREATE_FTS_INDEX_LYRICS);
    for (final trigger in CREATE_TRIGGERS_FTS) {
      await database.execute(trigger);
    }

    await database.insert('tracks', {
      'id': 'track-a',
      'path': '/music/alpha.mp3',
      'title': 'Alpha Song',
      'artist': 'Test Artist',
      'album': 'Test Album',
      'file_hash': 'hash-a',
      'date_added': 1,
      'date_modified': 1,
    });
    await database.insert('playlists', {
      'id': 'playlist-a',
      'name': 'Road Trip',
      'description': 'Driving favorites',
      'type': 'manual',
      'date_created': 1,
      'date_modified': 1,
    });
    await database.insert('lyrics', {
      'track_id': 'track-a',
      'plain_text': 'hello world lyrics',
    });
  });

  tearDown(() async {
    await database.close();
  });

  test('FTS indexes join through SQLite rowid, not text primary keys', () async {
    final tracks = await database.rawQuery(
      'SELECT t.id FROM tracks t JOIN tracks_fts fts ON t.rowid = fts.rowid WHERE tracks_fts MATCH ?',
      ['alpha*'],
    );
    final playlists = await database.rawQuery(
      'SELECT p.id FROM playlists p JOIN playlists_fts fts ON p.rowid = fts.rowid WHERE playlists_fts MATCH ?',
      ['road*'],
    );
    final lyrics = await database.rawQuery(
      'SELECT l.track_id FROM lyrics l JOIN lyrics_fts fts ON l.rowid = fts.rowid WHERE lyrics_fts MATCH ?',
      ['hello*'],
    );

    expect(tracks.single['id'], 'track-a');
    expect(playlists.single['id'], 'playlist-a');
    expect(lyrics.single['track_id'], 'track-a');
  });

  test('FTS update triggers replace the indexed text without stale matches', () async {
    await database.update(
      'tracks',
      {'title': 'Beta Song'},
      where: 'id = ?',
      whereArgs: ['track-a'],
    );

    final oldMatches = await database.rawQuery(
      'SELECT rowid FROM tracks_fts WHERE tracks_fts MATCH ?',
      ['alpha*'],
    );
    final newMatches = await database.rawQuery(
      'SELECT rowid FROM tracks_fts WHERE tracks_fts MATCH ?',
      ['beta*'],
    );

    expect(oldMatches, isEmpty);
    expect(newMatches, hasLength(1));
  });
}

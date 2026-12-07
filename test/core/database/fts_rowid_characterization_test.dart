import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/database/database_schema.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('tracks FTS5 trigger rejects a non-numeric scanner ID', () async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);

    await db.execute('''
      CREATE TABLE tracks (
        id TEXT PRIMARY KEY,
        title TEXT,
        artist TEXT,
        album TEXT,
        genre TEXT,
        composer TEXT
      )
    ''');
    await db.execute(CREATE_FTS_INDEX_TRACKS);
    await db.execute(CREATE_TRIGGERS_FTS[0]);

    await expectLater(
      db.insert('tracks', {
        'id': '1790000000000_d41d8cd98f00b204',
        'title': 'Scanner title',
        'artist': 'Scanner artist',
        'album': 'Scanner album',
        'genre': 'Test',
        'composer': 'Test composer',
      }),
      throwsA(isA<DatabaseException>()),
    );

    expect(await db.query('tracks'), isEmpty);
  });

  test('tracks FTS5 trigger accepts a numeric legacy ID', () async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);

    await db.execute('''
      CREATE TABLE tracks (
        id TEXT PRIMARY KEY,
        title TEXT,
        artist TEXT,
        album TEXT,
        genre TEXT,
        composer TEXT
      )
    ''');
    await db.execute(CREATE_FTS_INDEX_TRACKS);
    await db.execute(CREATE_TRIGGERS_FTS[0]);

    await db.insert('tracks', {
      'id': '123',
      'title': 'Numeric legacy title',
      'artist': 'Artist',
      'album': 'Album',
      'genre': 'Test',
      'composer': 'Composer',
    });

    final matches = await db.rawQuery(
      "SELECT rowid FROM tracks_fts WHERE tracks_fts MATCH ?",
      ['Numeric'],
    );
    expect(matches, hasLength(1));
    expect(matches.single['rowid'], 123);
  });

  test('playlist FTS5 trigger rejects a smart playlist ID', () async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);

    await db.execute('''
      CREATE TABLE playlists (
        id TEXT PRIMARY KEY,
        name TEXT,
        description TEXT
      )
    ''');
    await db.execute(CREATE_FTS_INDEX_PLAYLISTS);
    await db.execute(CREATE_TRIGGERS_FTS[6]);

    await expectLater(
      db.insert('playlists', {
        'id': 'smart_1790000000000',
        'name': 'Smart mix',
        'description': 'Generated playlist',
      }),
      throwsA(isA<DatabaseException>()),
    );

    expect(await db.query('playlists'), isEmpty);
  });

  test('lyrics FTS5 trigger rejects a non-numeric track ID', () async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);

    await db.execute('''
      CREATE TABLE lyrics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        track_id TEXT UNIQUE,
        plain_text TEXT
      )
    ''');
    await db.execute(CREATE_FTS_INDEX_LYRICS);
    await db.execute(CREATE_TRIGGERS_FTS[3]);

    await expectLater(
      db.insert('lyrics', {
        'track_id': '1790000000000_d41d8cd98f00b204',
        'plain_text': 'A lyric line for FTS validation',
      }),
      throwsA(isA<DatabaseException>()),
    );

    expect(await db.query('lyrics'), isEmpty);
  });
}

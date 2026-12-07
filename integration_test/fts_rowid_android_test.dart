import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mudoo/core/database/database_schema.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android sqflite reproduces canonical FTS5 nonnumeric rowid behavior',
    (_) async {
      final db = await openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);

      final version = await db.rawQuery(
        'SELECT sqlite_version() AS version',
      );
      final compileOptions = await db.rawQuery('PRAGMA compile_options');
      final fts5Option = compileOptions.any(
        (row) => row.values.any(
          (value) => value.toString().toUpperCase().contains('FTS5'),
        ),
      );
      // This output records the exact Android SQLite runtime used by CI.
      // FTS5 creation below remains the authoritative capability check.
      // ignore: avoid_print
      print("Android SQLite version: ${version.first["version"]}");
      // ignore: avoid_print
      print('SQLite compile options report FTS5: $fts5Option');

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
      await db.execute('''
        CREATE TABLE playlists (
          id TEXT PRIMARY KEY,
          name TEXT,
          description TEXT
        )
      ''');
      await db.execute('''
        CREATE TABLE lyrics (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          track_id TEXT UNIQUE,
          plain_text TEXT
        )
      ''');

      await db.execute(CREATE_FTS_INDEX_TRACKS);
      await db.execute(CREATE_FTS_INDEX_PLAYLISTS);
      await db.execute(CREATE_FTS_INDEX_LYRICS);

      for (final triggerIndex in [0, 1, 2, 3, 4, 5, 6, 7, 8]) {
        await db.execute(CREATE_TRIGGERS_FTS[triggerIndex]);
      }

      const scannerId = '1790000000000_d41d8cd98f00b204';
      await expectLater(
        db.transaction((txn) async {
          await txn.insert('tracks', {
            'id': scannerId,
            'title': 'Scanner title',
            'artist': 'Scanner artist',
            'album': 'Scanner album',
            'genre': 'Test',
            'composer': 'Test composer',
          });
        }),
        throwsA(isA<DatabaseException>()),
      );
      expect(await db.query('tracks'), isEmpty);

      await db.insert('tracks', {
        'id': '123',
        'title': 'Numeric legacy title',
        'artist': 'Artist',
        'album': 'Album',
        'genre': 'Test',
        'composer': 'Composer',
      });
      var trackMatches = await db.rawQuery(
        'SELECT rowid FROM tracks_fts WHERE tracks_fts MATCH ?',
        ['Numeric'],
      );
      expect(trackMatches, hasLength(1));
      expect(trackMatches.single['rowid'], 123);

      await db.update(
        'tracks',
        {'title': 'Updated indexed title'},
        where: 'id = ?',
        whereArgs: ['123'],
      );
      trackMatches = await db.rawQuery(
        'SELECT rowid FROM tracks_fts WHERE tracks_fts MATCH ?',
        ['Numeric'],
      );
      expect(trackMatches, isEmpty);
      trackMatches = await db.rawQuery(
        'SELECT rowid FROM tracks_fts WHERE tracks_fts MATCH ?',
        ['Updated'],
      );
      expect(trackMatches, hasLength(1));

      await db.delete('tracks', where: 'id = ?', whereArgs: ['123']);
      trackMatches = await db.rawQuery(
        'SELECT rowid FROM tracks_fts WHERE tracks_fts MATCH ?',
        ['Updated'],
      );
      expect(trackMatches, isEmpty);

      await expectLater(
        db.insert('playlists', {
          'id': 'smart_1790000000000',
          'name': 'Smart mix',
          'description': 'Generated playlist',
        }),
        throwsA(isA<DatabaseException>()),
      );
      expect(await db.query('playlists'), isEmpty);

      await expectLater(
        db.insert('lyrics', {
          'track_id': scannerId,
          'plain_text': 'A lyric line for FTS validation',
        }),
        throwsA(isA<DatabaseException>()),
      );
      expect(await db.query('lyrics'), isEmpty);

      await db.insert('lyrics', {
        'track_id': '456',
        'plain_text': 'Numeric lyric control',
      });
      final lyricMatches = await db.rawQuery(
        'SELECT rowid FROM lyrics_fts WHERE lyrics_fts MATCH ?',
        ['Numeric'],
      );
      expect(lyricMatches, hasLength(1));
      expect(lyricMatches.single['rowid'], 456);
    },
  );
}

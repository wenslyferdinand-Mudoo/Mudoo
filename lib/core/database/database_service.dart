// cspell:disable
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'database_schema.dart';

/// =====================================================
/// MUDOO DATABASE SERVICE
/// Central SQLite database for offline-first architecture
/// =====================================================
class MudooDatabase {
  static final MudooDatabase _instance = MudooDatabase._internal();
  factory MudooDatabase() => _instance;
  MudooDatabase._internal();
  MudooDatabase.internal();

  Database? _database;

  /// Inject custom database for isolated SQLite tests.
  @visibleForTesting
  void setDatabaseForTesting(Database? db) {
    _database = db;
  }

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'mudoo_library.db');

    return await openDatabase(
      path,
      version: MEDIA_LIBRARY_DB_VERSION,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA journal_mode = WAL');
    await db.execute('PRAGMA synchronous = NORMAL');
    await db.execute('PRAGMA cache_size = -2000');
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    for (final sql in ALL_CREATE_TABLES) {
      await db.execute(sql);
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      final columns = await db.rawQuery('PRAGMA table_info(tracks)');
      final columnNames = columns.map((c) => c['name'] as String).toSet();

      final newColumns = {
        'composer': 'TEXT',
        'content_hash': 'TEXT',
        'mime_type': 'TEXT',
        'has_embedded_art': 'INTEGER DEFAULT 0',
        'has_embedded_lyrics': 'INTEGER DEFAULT 0',
        'is_metadata_complete': 'INTEGER DEFAULT 0',
        'has_user_edits': 'INTEGER DEFAULT 0',
        'indexed_at': 'INTEGER',
        'index_status': "TEXT DEFAULT 'unindexed'",
        'media_type': "TEXT DEFAULT 'music'",
      };

      for (final entry in newColumns.entries) {
        if (!columnNames.contains(entry.key)) {
          await db.execute(
            'ALTER TABLE tracks ADD COLUMN ${entry.key} ${entry.value}',
          );
        }
      }

      // The v2 FTS definitions used application TEXT ids as FTS rowids.
      // They are rebuilt by the v3 migration below.
    }

    if (oldVersion < 3) {
      // Rebuild only derived FTS indexes. Source tables and user rows are untouched.
      const oldTriggers = [
        'tracks_ai', 'tracks_ad', 'tracks_au',
        'lyrics_ai', 'lyrics_ad', 'lyrics_au',
        'playlists_ai', 'playlists_ad', 'playlists_au',
      ];
      for (final trigger in oldTriggers) {
        await db.execute('DROP TRIGGER IF EXISTS $trigger');
      }

      await db.execute('DROP TABLE IF EXISTS tracks_fts');
      await db.execute('DROP TABLE IF EXISTS lyrics_fts');
      await db.execute('DROP TABLE IF EXISTS playlists_fts');

      await db.execute(CREATE_FTS_INDEX_TRACKS);
      await db.execute(CREATE_FTS_INDEX_LYRICS);
      await db.execute(CREATE_FTS_INDEX_PLAYLISTS);

      for (final trigger in CREATE_TRIGGERS_FTS) {
        await db.execute(trigger);
      }

      await db.execute(
        'INSERT INTO tracks_fts(track_id, title, artist, album, genre, composer) '
        'SELECT id, title, artist, album, genre, composer FROM tracks',
      );
      await db.execute(
        'INSERT INTO lyrics_fts(track_id, plain_text) '
        'SELECT track_id, plain_text FROM lyrics',
      );
      await db.execute(
        'INSERT INTO playlists_fts(playlist_id, name, description) '
        'SELECT id, name, description FROM playlists',
      );
    }
  }

  /// Invoke the real upgrade path against an isolated database in tests.
  @visibleForTesting
  Future<void> upgradeForTesting(
    Database db, {
    required int oldVersion,
    required int newVersion,
  }) => _onUpgrade(db, oldVersion, newVersion);

  /// Update an existing track without DELETE/INSERT REPLACE semantics.
  /// REPLACE can delete the parent row and cascade-delete playlist/history/lyrics.
  Future<void> upsertTrack(Map<String, dynamic> track) async {
    final id = track['id'];
    if (id is! String || id.isEmpty) {
      throw ArgumentError.value(id, 'track[id]', 'A non-empty TEXT id is required.');
    }

    final db = await database;
    await db.transaction((txn) async {
      final existing = await txn.query(
        'tracks',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (existing.isEmpty) {
        await txn.insert('tracks', track);
        return;
      }

      final updates = Map<String, dynamic>.from(track)..remove('id');
      if (updates.isNotEmpty) {
        await txn.update('tracks', updates, where: 'id = ?', whereArgs: [id]);
      }
    });
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  Future<int> insertTrack(Map<String, dynamic> track) async {
    final db = await database;
    return db.insert(
      'tracks',
      track,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateTrack(String id, Map<String, dynamic> track) async {
    final db = await database;
    return db.update('tracks', track, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteTrack(String id) async {
    final db = await database;
    return db.delete('tracks', where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, dynamic>?> getTrack(String id) async {
    final db = await database;
    final results = await db.query(
      'tracks',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<Map<String, dynamic>?> getTrackByPath(String path) async {
    final db = await database;
    final results = await db.query(
      'tracks',
      where: 'path = ?',
      whereArgs: [path],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<List<Map<String, dynamic>>> getAllTracks({
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    final db = await database;
    return db.query(
      'tracks',
      orderBy: orderBy ?? 'date_added DESC',
      limit: limit,
      offset: offset,
    );
  }

  Future<List<Map<String, dynamic>>> searchTracks(String query) async {
    final db = await database;
    try {
      return await db.rawQuery(
        '''
        SELECT t.* FROM tracks t
        JOIN tracks_fts fts ON t.id = fts.track_id
        WHERE tracks_fts MATCH ?
        ORDER BY rank
      ''',
        ['$query*'],
      );
    } catch (e) {
      final searchTerm = '%$query%';
      return db.query(
        'tracks',
        where: 'title LIKE ? OR artist LIKE ? OR album LIKE ? OR genre LIKE ?',
        whereArgs: [searchTerm, searchTerm, searchTerm, searchTerm],
        orderBy: 'title',
      );
    }
  }

  Future<List<Map<String, dynamic>>> searchPlaylists(String query) async {
    final db = await database;
    try {
      return await db.rawQuery(
        '''
        SELECT p.* FROM playlists p
        JOIN playlists_fts fts ON p.id = fts.playlist_id
        WHERE playlists_fts MATCH ?
        ORDER BY rank
      ''',
        ['$query*'],
      );
    } catch (e) {
      final searchTerm = '%$query%';
      return db.query(
        'playlists',
        where: 'name LIKE ? OR description LIKE ?',
        whereArgs: [searchTerm, searchTerm],
        orderBy: 'name',
      );
    }
  }

  Future<List<Map<String, dynamic>>> searchLyrics(String query) async {
    final db = await database;
    try {
      return await db.rawQuery(
        '''
        SELECT l.*, t.title, t.artist FROM lyrics l
        JOIN tracks t ON l.track_id = t.id
        JOIN lyrics_fts fts ON l.track_id = fts.track_id
        WHERE lyrics_fts MATCH ?
        ORDER BY rank
      ''',
        ['$query*'],
      );
    } catch (e) {
      final searchTerm = '%$query%';
      return db.rawQuery(
        '''
        SELECT l.*, t.title, t.artist FROM lyrics l
        JOIN tracks t ON l.track_id = t.id
        WHERE l.plain_text LIKE ?
        ''',
        [searchTerm],
      );
    }
  }

  Future<Map<String, List<Map<String, dynamic>>>> searchAll(
    String query,
  ) async {
    final results = await Future.wait([
      searchTracks(query),
      searchPlaylists(query),
      searchLyrics(query),
    ]);

    final tracks = results[0];
    final playlists = results[1];
    final lyrics = results[2];

    final albums = <String, Map<String, dynamic>>{};
    final artists = <String, Map<String, dynamic>>{};

    for (final track in tracks) {
      if (track['album'] != null) {
        albums.putIfAbsent(
          track['album'] as String,
          () => {
            'name': track['album'],
            'artist': track['artist'],
            'cover_art_path': track['cover_art_path'],
          },
        );
      }
      if (track['artist'] != null) {
        artists.putIfAbsent(
          track['artist'] as String,
          () => {
            'name': track['artist'],
            'cover_art_path': track['cover_art_path'],
          },
        );
      }
    }

    return {
      'tracks': tracks,
      'playlists': playlists,
      'lyrics': lyrics,
      'albums': albums.values.toList(),
      'artists': artists.values.toList(),
    };
  }

  Future<void> insertTracksBatch(List<Map<String, dynamic>> tracks) async {
    final db = await database;
    final batch = db.batch();
    for (final track in tracks) {
      batch.insert(
        'tracks',
        track,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<int> getTrackCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM tracks');
    return result.first['count'] as int? ?? 0;
  }

  Future<int> getTotalDuration() async {
    final db = await database;
    final result = await db.rawQuery('SELECT SUM(duration_ms) as total FROM tracks');
    return result.first['total'] as int? ?? 0;
  }
}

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
  static final MudooDatabase instance = MudooDatabase._internal();
  MudooDatabase._internal();

  Database? _database;
  Future<Database>? _openingDatabase;
  Future<Database> Function()? _databaseOpenerForTesting;

  /// Inject a real SQLite connection into the singleton for isolated tests.
  @visibleForTesting
  void setDatabaseForTesting(Database? db) {
    _database = db;
    _openingDatabase = null;
  }

  /// Inject a controlled opener to prove concurrent callers share one open.
  @visibleForTesting
  void setDatabaseOpenerForTesting(Future<Database> Function()? opener) {
    _databaseOpenerForTesting = opener;
    _database = null;
    _openingDatabase = null;
  }

  Future<Database> get database async {
    final current = _database;
    if (current != null) return current;

    // Publish the opening future before awaiting it. Every concurrent caller
    // observes the same future and cannot open a second SQLite connection.
    final opening = _openingDatabase ??= _initDatabase();
    try {
      final opened = await opening;
      _database ??= opened;
      return _database!;
    } finally {
      if (identical(_openingDatabase, opening)) {
        _openingDatabase = null;
      }
    }
  }

  Future<Database> _initDatabase() async {
    final testOpener = _databaseOpenerForTesting;
    if (testOpener != null) return testOpener();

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
    await db.execute('PRAGMA cache_size = -2000'); // 2MB cache
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    // Core tables and ordinary indexes are mandatory. FTS5 is optional because
    // some Android SQLite builds do not ship the FTS5 module (notably older
    // vendor images). A missing FTS module must never prevent the local
    // library database from opening.
    for (final sql in ALL_CREATE_TABLES) {
      if (sql.contains('VIRTUAL TABLE') || sql.contains('_fts')) {
        continue;
      }
      await db.execute(sql);
    }
    await _tryCreateFtsIndexes(db);
  }

  Future<void> _tryCreateFtsIndexes(Database db) async {
    try {
      await db.execute(CREATE_FTS_INDEX_TRACKS);
      await db.execute(CREATE_FTS_INDEX_LYRICS);
      await db.execute(CREATE_FTS_INDEX_PLAYLISTS);
      for (final trigger in CREATE_TRIGGERS_FTS) {
        await db.execute(trigger);
      }
    } on DatabaseException catch (error) {
      if (error.toString().toLowerCase().contains('no such module: fts5')) {
        // Search methods already fall back to parameterized LIKE queries.
        return;
      }
      rethrow;
    }
  }

  Future<void> _rebuildFtsIndexes(DatabaseExecutor db) async {
    try {
      for (final name in [
        'tracks_ai',
        'tracks_ad',
        'tracks_au',
        'lyrics_ai',
        'lyrics_ad',
        'lyrics_au',
        'playlists_ai',
        'playlists_ad',
        'playlists_au',
      ]) {
        await db.execute('DROP TRIGGER IF EXISTS $name');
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

      // Populate indexes from the canonical relational tables using SQLite's
      // integer rowid; text IDs remain unchanged in the source tables.
      await db.execute(
        'INSERT INTO tracks_fts(rowid, title, artist, album, genre, composer) SELECT rowid, title, artist, album, genre, composer FROM tracks',
      );
      await db.execute(
        'INSERT INTO lyrics_fts(rowid, plain_text) SELECT rowid, plain_text FROM lyrics',
      );
      await db.execute(
        'INSERT INTO playlists_fts(rowid, name, description) SELECT rowid, name, description FROM playlists',
      );
    } on DatabaseException catch (error) {
      if (error.toString().toLowerCase().contains('no such module: fts5')) {
        // FTS is derived and optional. Relational data remains authoritative.
        return;
      }
      rethrow;
    }
  }

  Future<void> _onUpgrade(
    DatabaseExecutor db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2 && newVersion >= 2) {
      // Migration for Version 2: Add new columns to tracks table if they don't exist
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
    }

    if (oldVersion < 3 && newVersion >= 3) {
      // Rebuild derived full-text indexes against SQLite's integer rowid.
      // The application data tables (tracks, playlists, lyrics) are untouched.
      await _rebuildFtsIndexes(db);
    }
  }

  /// Invoke the real upgrade path against an isolated database in tests.
  @visibleForTesting
  Future<void> upgradeForTesting(
    DatabaseExecutor db, {
    required int oldVersion,
    required int newVersion,
  }) => _onUpgrade(db, oldVersion, newVersion);

  /// Insert-or-update a track inside [txn] without SQLite REPLACE semantics.
  /// REPLACE deletes the conflicting parent row before inserting it, which
  /// would cascade-delete playlist_tracks, history and lyrics relations.
  Future<int> _upsertTrackInTransaction(
    Transaction txn,
    Map<String, dynamic> track,
  ) async {
    final id = track['id'];
    if (id is! String || id.isEmpty) {
      throw ArgumentError.value(
        id,
        'track[id]',
        'A non-empty TEXT id is required.',
      );
    }

    final existing = await txn.query(
      'tracks',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (existing.isEmpty) {
      return txn.insert('tracks', track);
    }

    // date_added records first indexation; an upsert never rewrites it.
    final updates = Map<String, dynamic>.from(track)
      ..remove('id')
      ..remove('date_added');
    if (updates.isEmpty) return 0;
    return txn.update('tracks', updates, where: 'id = ?', whereArgs: [id]);
  }

  /// Insert or update a playlist without REPLACE semantics so existing
  /// playlist_tracks relations are preserved.
  Future<void> upsertPlaylist(Map<String, dynamic> playlist) async {
    final id = playlist['id'];
    if (id is! String || id.isEmpty) {
      throw ArgumentError.value(
        id,
        'playlist[id]',
        'A non-empty TEXT id is required.',
      );
    }

    final db = await database;
    await db.transaction((txn) async {
      final existing = await txn.query(
        'playlists',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (existing.isEmpty) {
        await txn.insert('playlists', playlist);
        return;
      }

      // date_created records playlist creation; an upsert never rewrites it.
      final updates = Map<String, dynamic>.from(playlist)
        ..remove('id')
        ..remove('date_created');
      if (updates.isNotEmpty) {
        await txn.update(
          'playlists',
          updates,
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    });
  }

  /// Close database connection
  Future<void> close() async {
    final pendingOpen = _openingDatabase;
    Database? opened;
    try {
      opened = _database ?? (pendingOpen == null ? null : await pendingOpen);
    } finally {
      _database = null;
      _openingDatabase = null;
      _databaseOpenerForTesting = null;
    }
    await opened?.close();
  }

  /// =====================================================
  /// CRUD OPERATIONS FOR TRACKS
  /// =====================================================

  /// Insert a track or update its existing row without REPLACE semantics.
  /// Child relations (playlist_tracks, listening_history, lyrics) survive.
  Future<int> insertTrack(Map<String, dynamic> track) async {
    final db = await database;
    return db.transaction((txn) => _upsertTrackInTransaction(txn, track));
  }

  Future<void> upsertTrack(Map<String, dynamic> track) async {
    await insertTrack(track);
  }

  Future<int> updateTrack(String id, Map<String, dynamic> track) async {
    final db = await database;
    return await db.update('tracks', track, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteTrack(String id) async {
    final db = await database;
    return await db.delete('tracks', where: 'id = ?', whereArgs: [id]);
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
    return await db.query(
      'tracks',
      orderBy: orderBy ?? 'date_added DESC',
      limit: limit,
      offset: offset,
    );
  }

  Future<List<Map<String, dynamic>>> searchTracks(String query) async {
    final db = await database;
    // Use FTS if available, fallback to LIKE
    try {
      return await db.rawQuery(
        '''
        SELECT t.* FROM tracks t
        JOIN tracks_fts fts ON t.rowid = fts.rowid
        WHERE tracks_fts MATCH ?
        ORDER BY rank
      ''',
        ['$query*'],
      );
    } catch (e) {
      // Fallback to LIKE search
      final searchTerm = '%$query%';
      return await db.query(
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
        JOIN playlists_fts fts ON p.rowid = fts.rowid
        WHERE playlists_fts MATCH ?
        ORDER BY rank
      ''',
        ['$query*'],
      );
    } catch (e) {
      final searchTerm = '%$query%';
      return await db.query(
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
        JOIN lyrics_fts fts ON l.rowid = fts.rowid
        WHERE lyrics_fts MATCH ?
        ORDER BY rank
      ''',
        ['$query*'],
      );
    } catch (e) {
      final searchTerm = '%$query%';
      return await db.rawQuery(
        '''
        SELECT l.*, t.title, t.artist FROM lyrics l
        JOIN tracks t ON l.track_id = t.id
        WHERE l.plain_text LIKE ?
        ''',
        [searchTerm],
      );
    }
  }

  /// Categorized search across tracks, artists, albums, playlists, and lyrics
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

    // Extract unique albums and artists from tracks results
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

  /// =====================================================
  /// BATCH OPERATIONS
  /// =====================================================

  Future<void> insertTracksBatch(List<Map<String, dynamic>> tracks) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final track in tracks) {
        await _upsertTrackInTransaction(txn, track);
      }
    });
  }

  /// =====================================================
  /// STATISTICS & ANALYTICS
  /// =====================================================

  Future<int> getTrackCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM tracks');
    return result.first['count'] as int? ?? 0;
  }

  Future<int> getTotalDuration() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT SUM(duration_ms) as total FROM tracks',
    );
    return result.first['total'] as int? ?? 0;
  }

  Future<List<Map<String, dynamic>>> getDuplicateTracks() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT * FROM tracks
      WHERE file_hash IN (
        SELECT file_hash FROM tracks
        WHERE file_hash IS NOT NULL
        GROUP BY file_hash
        HAVING COUNT(*) > 1
      )
      ORDER BY file_hash, date_added
    ''');
  }

  /// =====================================================
  /// PLAYLIST OPERATIONS
  /// =====================================================

  Future<String> createPlaylist({
    required String name,
    String? description,
    String type = 'manual',
    String? filterCriteria,
  }) async {
    final db = await database;
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert('playlists', {
      'id': id,
      'name': name,
      'description': description,
      'type': type,
      'filter_criteria': filterCriteria,
      'date_created': now,
      'date_modified': now,
    });

    return id;
  }

  Future<void> addTrackToPlaylist(
    String playlistId,
    String trackId, {
    int? position,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    // Get max position if not specified
    if (position == null) {
      final result = await db.rawQuery(
        '''
        SELECT MAX(position) as max_pos FROM playlist_tracks WHERE playlist_id = ?
      ''',
        [playlistId],
      );
      position = (result.first['max_pos'] as int? ?? -1) + 1;
    }

    await db.insert('playlist_tracks', {
      'playlist_id': playlistId,
      'track_id': trackId,
      'position': position,
      'date_added': now,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);

    // Update playlist stats
    await _updatePlaylistStats(playlistId);
  }

  Future<void> _updatePlaylistStats(String playlistId) async {
    final db = await database;
    await db.rawQuery(
      '''
      UPDATE playlists 
      SET track_count = (SELECT COUNT(*) FROM playlist_tracks WHERE playlist_id = ?),
          duration_ms = (SELECT SUM(t.duration_ms) FROM playlist_tracks pt 
                         JOIN tracks t ON pt.track_id = t.id 
                         WHERE pt.playlist_id = ?),
          date_modified = ?
      WHERE id = ?
    ''',
      [
        playlistId,
        playlistId,
        DateTime.now().millisecondsSinceEpoch,
        playlistId,
      ],
    );
  }

  Future<List<Map<String, dynamic>>> getPlaylists({String? type}) async {
    final db = await database;
    if (type != null) {
      return await db.query(
        'playlists',
        where: 'type = ?',
        whereArgs: [type],
        orderBy: 'date_modified DESC',
      );
    }
    return await db.query('playlists', orderBy: 'date_modified DESC');
  }

  Future<List<Map<String, dynamic>>> getPlaylistTracks(
    String playlistId,
  ) async {
    final db = await database;
    return await db.rawQuery(
      '''
      SELECT t.*, pt.position, pt.date_added as added_to_playlist_at
      FROM tracks t
      JOIN playlist_tracks pt ON t.id = pt.track_id
      WHERE pt.playlist_id = ?
      ORDER BY pt.position
    ''',
      [playlistId],
    );
  }

  /// =====================================================
  /// LISTENING HISTORY
  /// =====================================================

  Future<void> recordPlayEvent({
    required String trackId,
    required int durationListenedMs,
    double? completionPercentage,
    String? context,
    bool shuffleEnabled = false,
    String? repeatMode,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.transaction((txn) async {
      await txn.insert('listening_history', {
        'track_id': trackId,
        'played_at': now,
        'duration_listened_ms': durationListenedMs,
        'completion_percentage': completionPercentage,
        'context': context,
        'shuffle_enabled': shuffleEnabled ? 1 : 0,
        'repeat_mode': repeatMode,
      });

      // Keep the history row and aggregate counters atomic.
      await txn.rawUpdate(
        '''
        UPDATE tracks
        SET play_count = play_count + 1,
            last_played = ?
        WHERE id = ?
        ''',
        [now, trackId],
      );
    });
  }

  Future<void> recordSkipEvent(String trackId) async {
    final db = await database;
    await db.rawQuery(
      '''
      UPDATE tracks SET skip_count = skip_count + 1 WHERE id = ?
    ''',
      [trackId],
    );
  }

  /// Set a favorite state explicitly; unlike toggleFavorite this is idempotent.
  Future<void> setFavorite(String trackId, {required bool favorite}) async {
    final db = await database;
    await db.update(
      'tracks',
      {'is_favorite': favorite ? 1 : 0},
      where: 'id = ?',
      whereArgs: [trackId],
    );
  }

  Future<void> toggleFavorite(String trackId) async {
    final db = await database;
    await db.rawQuery(
      '''
      UPDATE tracks SET is_favorite = CASE WHEN is_favorite = 1 THEN 0 ELSE 1 END
      WHERE id = ?
    ''',
      [trackId],
    );
  }

  /// =====================================================
  /// SMART PLAYLIST GENERATION
  /// =====================================================

  Future<List<Map<String, dynamic>>> getMostPlayedTracks({
    int limit = 50,
  }) async {
    final db = await database;
    return await db.query(
      'tracks',
      orderBy: 'play_count DESC, last_played DESC',
      limit: limit,
    );
  }

  Future<List<Map<String, dynamic>>> getRecentlyPlayedTracks({
    int limit = 50,
  }) async {
    final db = await database;
    return await db.query(
      'tracks',
      where: 'last_played IS NOT NULL',
      orderBy: 'last_played DESC',
      limit: limit,
    );
  }

  Future<List<Map<String, dynamic>>> getRecentlyAddedTracks({
    int limit = 50,
  }) async {
    final db = await database;
    return await db.query('tracks', orderBy: 'date_added DESC', limit: limit);
  }

  Future<List<Map<String, dynamic>>> getFavoriteTracks({
    int limit = 100,
  }) async {
    final db = await database;
    return await db.query(
      'tracks',
      where: 'is_favorite = 1',
      orderBy: 'last_played DESC',
      limit: limit,
    );
  }

  /// =====================================================
  /// ANALYTICS QUERIES
  /// =====================================================

  Future<Map<String, dynamic>> getListeningStats({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final db = await database;
    final start = startDate.millisecondsSinceEpoch;
    final end = endDate.millisecondsSinceEpoch;

    // Total plays and duration
    final playStats = await db.rawQuery(
      '''
      SELECT 
        COUNT(*) as total_plays,
        SUM(duration_listened_ms) as total_duration,
        COUNT(DISTINCT track_id) as unique_tracks
      FROM listening_history
      WHERE played_at BETWEEN ? AND ?
    ''',
      [start, end],
    );

    // Top tracks
    final topTracks = await db.rawQuery(
      '''
      SELECT t.*, COUNT(*) as play_count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ?
      GROUP BY t.id
      ORDER BY play_count DESC
      LIMIT 10
    ''',
      [start, end],
    );

    // Top artists
    final topArtists = await db.rawQuery(
      '''
      SELECT artist, COUNT(*) as play_count, SUM(duration_listened_ms) as total_duration
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ?
      GROUP BY artist
      ORDER BY play_count DESC
      LIMIT 10
    ''',
      [start, end],
    );

    // Top genres
    final topGenres = await db.rawQuery(
      '''
      SELECT genre, COUNT(*) as play_count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at BETWEEN ? AND ? AND t.genre IS NOT NULL
      GROUP BY genre
      ORDER BY play_count DESC
      LIMIT 10
    ''',
      [start, end],
    );

    return {
      'total_plays': playStats.first['total_plays'] ?? 0,
      'total_duration_ms': playStats.first['total_duration'] ?? 0,
      'unique_tracks': playStats.first['unique_tracks'] ?? 0,
      'top_tracks': topTracks,
      'top_artists': topArtists,
      'top_genres': topGenres,
    };
  }

  /// =====================================================
  /// FINGERPRINT OPERATIONS
  /// =====================================================

  Future<int> queueFingerprint(
    String fingerprintData,
    String? recordingPath,
  ) async {
    final db = await database;
    return await db.insert('audio_fingerprints', {
      'fingerprint_data': fingerprintData,
      'recording_path': recordingPath,
      'recorded_at': DateTime.now().millisecondsSinceEpoch,
      'is_processed': 0,
    });
  }

  Future<List<Map<String, dynamic>>> getUnprocessedFingerprints() async {
    final db = await database;
    return await db.query(
      'audio_fingerprints',
      where: 'is_processed = 0',
      orderBy: 'recorded_at',
    );
  }

  Future<void> updateFingerprintResult(
    int id, {
    required String? trackId,
    required double? confidence,
    required String? metadata,
  }) async {
    final db = await database;
    await db.update(
      'audio_fingerprints',
      {
        'is_processed': 1,
        'result_track_id': trackId,
        'result_confidence': confidence,
        'result_metadata': metadata,
        'processed_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// =====================================================
  /// SETTINGS
  /// =====================================================

  Future<void> setSetting(String key, dynamic value) async {
    final db = await database;
    await db.insert('settings', {
      'key': key,
      'value': value.toString(),
      'value_type': value.runtimeType.toString(),
      'date_modified': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Delete one setting without changing the database schema.
  Future<int> deleteSetting(String key) async {
    final db = await database;
    return db.delete('settings', where: 'key = ?', whereArgs: [key]);
  }

  Future<String?> getSetting(String key) async {
    final db = await database;
    final results = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return results.isNotEmpty ? results.first['value'] as String? : null;
  }

  /// =====================================================
  /// MAINTENANCE
  /// =====================================================

  Future<void> vacuum() async {
    final db = await database;
    await db.execute('VACUUM');
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('listening_history');
      await txn.delete('playlist_tracks');
      await txn.delete('playlists');
      await txn.delete('tracks');
      await txn.delete('albums');
      await txn.delete('artists');
      await txn.delete('genres');
      await txn.delete('metadata_cache');
      await txn.delete('audio_fingerprints');
    });
  }

  /// Purges listening history, listening analytics, and resets play statistics on all tracks.
  Future<void> clearListeningHistory() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('listening_history');
      await txn.delete('listening_analytics');
      await txn.update('tracks', {
        'play_count': 0,
        'skip_count': 0,
        'last_played': null,
      });
    });
  }
}

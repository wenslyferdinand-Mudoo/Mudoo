// ignore_for_file: constant_identifier_names
import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'database_schema.dart';
import '../logger.dart';

/// =====================================================
/// MUDOO DATABASE SERVICE
/// Central SQLite database for offline-first architecture
/// =====================================================
class MudooDatabase {
  static final MudooDatabase _instance = MudooDatabase._internal();
  factory MudooDatabase() => _instance;
  MudooDatabase._internal();

  Database? _database;

  Future<void> initialize() async {
    await database;
  }

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'mudoo_library.db');

    final db = await openDatabase(
      path,
      version: MEDIA_LIBRARY_DB_VERSION,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

    // Run migration from concurrent sources if necessary
    await _migrateFromLegacySources(db);

    return db;
  }

  Future<void> _onCreate(Database db, int version) async {
    for (final sql in ALL_CREATE_TABLES) {
      await db.execute(sql);
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Version 2 added many tables and columns

      // 1. Add missing columns to existing tables
      final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table'");
      final tableNames = tables.map((row) => row['name'] as String).toList();

      if (tableNames.contains('tracks')) {
        await _addColumnIfNotExists(db, 'tracks', 'language', 'TEXT');
        await _addColumnIfNotExists(db, 'tracks', 'language_confidence', 'REAL DEFAULT 0.0');
      }

      if (tableNames.contains('lyrics')) {
        await _addColumnIfNotExists(db, 'lyrics', 'is_user_edited', 'INTEGER NOT NULL DEFAULT 0');
        await _addColumnIfNotExists(db, 'lyrics', 'format', 'TEXT NOT NULL DEFAULT \'plain\'');
      }

      if (tableNames.contains('audio_fingerprints')) {
        await _addColumnIfNotExists(db, 'audio_fingerprints', 'file_hash', 'TEXT UNIQUE');
        await _addColumnIfNotExists(db, 'audio_fingerprints', 'is_identified', 'INTEGER NOT NULL DEFAULT 0');
        await _addColumnIfNotExists(db, 'audio_fingerprints', 'identified_title', 'TEXT');
        await _addColumnIfNotExists(db, 'audio_fingerprints', 'identified_artist', 'TEXT');
        await _addColumnIfNotExists(db, 'audio_fingerprints', 'identified_album', 'TEXT');
      }

      // 2. Create new tables
      for (final sql in ALL_CREATE_TABLES) {
        await db.execute(sql);
      }
    }
  }

  Future<void> _addColumnIfNotExists(Database db, String table, String column, String type) async {
    final info = await db.rawQuery("PRAGMA table_info($table)");
    final columnExists = info.any((row) => row['name'] == column);
    if (!columnExists) {
      await db.execute("ALTER TABLE $table ADD COLUMN $column $type");
    }
  }

  /// Close database connection
  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  /// =====================================================
  /// MIGRATION LOGIC
  /// =====================================================

  Future<void> _migrateFromLegacySources(Database db) async {
    final prefs = await db.query('settings', where: 'key = ?', whereArgs: ['migration_completed']);
    if (prefs.isNotEmpty && prefs.first['value'] == 'true') return;

    Logger.info('Starting migration from legacy sources...');

    // 1. Migrate from Hive
    await _migrateFromHive(db);

    // 2. Migrate from legacy SQLite (mudoo.db)
    await _migrateFromLegacySQLite(db);

    await db.insert('settings', {
      'key': 'migration_completed',
      'value': 'true',
      'value_type': 'bool',
      'date_modified': DateTime.now().millisecondsSinceEpoch,
    });
    Logger.info('Migration completed successfully.');
  }

  Future<void> _migrateFromHive(Database db) async {
    try {
      // This assumes Hive.initFlutter() has been called or we call it here
      // Since we want to move AWAY from Hive, we do it carefully
      if (!Hive.isBoxOpen('favorites')) {
        await Hive.initFlutter();
      }

      // Favorites
      final favoritesBox = await Hive.openBox<String>('favorites');
      for (final songId in favoritesBox.values) {
        await db.update('tracks', {'is_favorite': 1}, where: 'id = ?', whereArgs: [songId]);
      }
      await favoritesBox.close();

      // History
      final historyBox = await Hive.openBox<Map>('history');
      for (final entry in historyBox.values) {
        await db.insert('listening_history', {
          'track_id': entry['songId'],
          'played_at': DateTime.parse(entry['played_at'] as String).millisecondsSinceEpoch,
          'duration_listened_ms': 0, // Unknown from Hive
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await historyBox.close();

      // Preferences
      final prefsBox = await Hive.openBox<dynamic>('preferences');
      for (final key in prefsBox.keys) {
        final value = prefsBox.get(key);
        await db.insert('settings', {
          'key': key.toString(),
          'value': value.toString(),
          'value_type': value.runtimeType.toString(),
          'date_modified': DateTime.now().millisecondsSinceEpoch,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await prefsBox.close();

      // Play counts
      final statsBox = await Hive.openBox<int>('stats');
      for (final key in statsBox.keys) {
        final count = statsBox.get(key);
        await db.update('tracks', {'play_count': count}, where: 'id = ?', whereArgs: [key.toString()]);
      }
      await statsBox.close();

      Logger.info('Hive migration done.');
    } catch (e) {
      Logger.error('Hive migration failed: $e');
    }
  }

  Future<void> _migrateFromLegacySQLite(Database db) async {
    try {
      final documentsDirectory = await getApplicationDocumentsDirectory();
      final legacyPath = join(documentsDirectory.path, 'mudoo.db');

      if (!await File(legacyPath).exists()) return;

      final legacyDb = await openDatabase(legacyPath);

      // Migrate tracks if they don't exist
      final legacyTracks = await legacyDb.query('tracks');
      for (final track in legacyTracks) {
        await db.insert('tracks', track, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      // Migrate playlists
      final legacyPlaylists = await legacyDb.query('playlists');
      for (final pl in legacyPlaylists) {
        await db.insert('playlists', pl, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      // Migrate playlist tracks
      // Check if table exists (it might be playlist_songs in one of the legacy ones)
      try {
        final legacyPT = await legacyDb.query('playlist_tracks');
        for (final pt in legacyPT) {
          await db.insert('playlist_tracks', pt, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      } catch (_) {
         try {
           final legacyPS = await legacyDb.query('playlist_songs');
           for (final ps in legacyPS) {
             await db.insert('playlist_tracks', {
               'playlist_id': ps['playlist_id'],
               'track_id': ps['song_id'],
               'position': ps['position'],
               'date_added': DateTime.now().millisecondsSinceEpoch,
             }, conflictAlgorithm: ConflictAlgorithm.ignore);
           }
         } catch (_) {}
      }

      // Migrate classifications
      try {
        final legacyClass = await legacyDb.query('classifications');
        for (final c in legacyClass) {
          await db.insert('classifications', c, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      } catch (_) {}

      // Migrate lyrics
      try {
        final legacyLyrics = await legacyDb.query('lyrics');
        for (final l in legacyLyrics) {
          await db.insert('lyrics', l, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      } catch (_) {}

      await legacyDb.close();
      Logger.info('Legacy SQLite migration done.');
    } catch (e) {
      Logger.error('Legacy SQLite migration failed: $e');
    }
  }

  /// =====================================================
  /// CRUD OPERATIONS FOR TRACKS
  /// =====================================================

  Future<int> insertTrack(Map<String, dynamic> track) async {
    final db = await database;
    final id = track['id'];
    if (id != null) {
      final existing = await getTrack(id.toString());
      if (existing != null) {
        return await updateTrack(id.toString(), track);
      }
    }
    return await db.insert(
      'tracks',
      track,
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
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
    try {
      return await db.rawQuery(
        '''
        SELECT t.* FROM tracks t
        JOIN tracks_fts fts ON t.id = fts.rowid
        WHERE tracks_fts MATCH ?
        ORDER BY rank
      ''',
        ['$query*'],
      );
    } catch (e) {
      final searchTerm = '%$query%';
      return await db.query(
        'tracks',
        where: 'title LIKE ? OR artist LIKE ? OR album LIKE ?',
        whereArgs: [searchTerm, searchTerm, searchTerm],
        orderBy: 'title',
      );
    }
  }

  /// =====================================================
  /// BATCH OPERATIONS
  /// =====================================================

  Future<void> insertTracksBatch(List<Map<String, dynamic>> tracks) async {
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final track in tracks) {
        batch.insert(
          'tracks',
          track,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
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

    await db.insert('listening_history', {
      'track_id': trackId,
      'played_at': now,
      'duration_listened_ms': durationListenedMs,
      'completion_percentage': completionPercentage,
      'context': context,
      'shuffle_enabled': shuffleEnabled ? 1 : 0,
      'repeat_mode': repeatMode,
    });

    await db.rawQuery(
      '''
      UPDATE tracks 
      SET play_count = play_count + 1,
          last_played = ?
      WHERE id = ?
    ''',
      [now, trackId],
    );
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
  /// SMART PLAYLIST GENERATION HELPERS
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
  /// CLASSIFICATION OPERATIONS
  /// =====================================================

  Future<void> saveClassification(Map<String, dynamic> classification) async {
    final db = await database;
    await db.insert('classifications', classification, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> getClassification(String trackId) async {
    final db = await database;
    final results = await db.query('classifications', where: 'track_id = ?', whereArgs: [trackId], limit: 1);
    return results.isNotEmpty ? results.first : null;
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
      await txn.delete('classifications');
      await txn.delete('settings');
    });
  }

  /// =====================================================
  /// GENERIC CRUD (Helper for Repository integration)
  /// =====================================================

  Future<int> insert(String table, Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert(table, data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> query(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    final db = await database;
    return await db.query(table, where: where, whereArgs: whereArgs, orderBy: orderBy, limit: limit);
  }

  Future<int> update(String table, Map<String, dynamic> data, {String? where, List<dynamic>? whereArgs}) async {
    final db = await database;
    return await db.update(table, data, where: where, whereArgs: whereArgs);
  }

  Future<int> delete(String table, {String? where, List<dynamic>? whereArgs}) async {
    final db = await database;
    return await db.delete(table, where: where, whereArgs: whereArgs);
  }

  Future<void> execute(String sql) async {
    final db = await database;
    await db.execute(sql);
  }
}

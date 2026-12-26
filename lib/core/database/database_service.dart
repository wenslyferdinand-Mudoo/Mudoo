// cspell:disable
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'database_schema.dart';
import 'recommendation_data_source.dart';
import 'package:uuid/uuid.dart';

/// =====================================================
/// MUDOO DATABASE SERVICE
/// Central SQLite database for offline-first architecture
/// =====================================================
class MudooDatabase implements RecommendationDataSource {
  static final MudooDatabase _instance = MudooDatabase._internal();
  static MudooDatabase get instance => _instance;
  factory MudooDatabase() => _instance;
  MudooDatabase._internal();

  Database? _database;
  Future<Database>? _databaseOpening;

  /// Inject custom database for unit testing.
  void setDatabaseForTesting(Database? db) {
    _database = db;
    _databaseOpening = null;
  }

  @override
  Future<Database> get database async {
    final current = _database;
    if (current != null) return current;

    final opening = _databaseOpening ??= _initDatabase();
    try {
      final opened = await opening;
      _database ??= opened;
      return _database!;
    } catch (_) {
      if (identical(_databaseOpening, opening)) {
        _databaseOpening = null;
      }
      rethrow;
    }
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
    await db.rawQuery('PRAGMA journal_mode = WAL');
    await db.execute('PRAGMA synchronous = NORMAL');
    await db.execute('PRAGMA cache_size = -2000'); // 2MB cache
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    // FTS5 est optionnel : absent sur certains appareils (module
    // fts5 manquant). Si la création d'un index FTS échoue, ses
    // triggers doivent aussi être ignorés — sinon chaque insert
    // échouerait sur la table FTS inexistante. La recherche retombe
    // alors sur le LIKE de secours ; le reste du schéma reste strict.
    var ftsAvailable = true;
    for (final sql in ALL_CREATE_TABLES) {
      final isTrigger = sql.startsWith('CREATE TRIGGER');
      if (isTrigger && !ftsAvailable) continue;
      try {
        await db.execute(sql);
      } on DatabaseException {
        if (sql.contains('fts5')) {
          ftsAvailable = false;
          continue;
        }
        if (isTrigger) continue;
        rethrow;
      }
    }
    for (final sql in CREATE_INDEXES) {
      await db.execute(sql);
    }
  }

  /// Exposes the production migration path to SQLite integration tests.
  Future<void> migrateForTesting(Database db, int oldVersion) =>
      _onUpgrade(db, oldVersion, MEDIA_LIBRARY_DB_VERSION);

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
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

    if (oldVersion < 3) {
      // FTS5 external-content tables require integer rowids. Earlier versions
      // incorrectly used TEXT business identifiers as rowids. Rebuild only the
      // derived search indexes; source tables and user data remain untouched.
      const triggerNames = [
        'tracks_ai',
        'tracks_ad',
        'tracks_au',
        'lyrics_ai',
        'lyrics_ad',
        'lyrics_au',
        'playlists_ai',
        'playlists_ad',
        'playlists_au',
      ];
      for (final name in triggerNames) {
        await db.execute('DROP TRIGGER IF EXISTS $name');
      }

      await db.execute('DROP TABLE IF EXISTS tracks_fts');
      await db.execute('DROP TABLE IF EXISTS lyrics_fts');
      await db.execute('DROP TABLE IF EXISTS playlists_fts');

      // FTS5 est optionnel : absent sur certains appareils (module
      // fts5 manquant). La recherche bascule alors sur le LIKE de
      // secours ; l'échec ne doit pas bloquer la migration.
      try {
        await db.execute(CREATE_FTS_INDEX_TRACKS);
        await db.execute(CREATE_FTS_INDEX_LYRICS);
        await db.execute(CREATE_FTS_INDEX_PLAYLISTS);

        for (final trigger in CREATE_TRIGGERS_FTS) {
          await db.execute(trigger);
        }

        await db.execute(
          "INSERT INTO tracks_fts(tracks_fts) VALUES('rebuild')",
        );
        await db.execute(
          "INSERT INTO lyrics_fts(lyrics_fts) VALUES('rebuild')",
        );
        await db.execute(
          "INSERT INTO playlists_fts(playlists_fts) VALUES('rebuild')",
        );
      } on DatabaseException {
        // module fts5 indisponible — index plein-texte ignoré
      }

      for (final sql in CREATE_INDEXES) {
        await db.execute(sql);
      }
    }

    if (oldVersion < 4) {
      // Migration v4 : détection de langue sur les pistes (TrackDao
      // écrit language/language_confidence depuis le scan métadonnées).
      final columns = await db.rawQuery('PRAGMA table_info(tracks)');
      final columnNames = columns.map((c) => c['name'] as String).toSet();
      if (!columnNames.contains('language')) {
        await db.execute('ALTER TABLE tracks ADD COLUMN language TEXT');
      }
      if (!columnNames.contains('language_confidence')) {
        await db.execute(
          'ALTER TABLE tracks ADD COLUMN language_confidence REAL',
        );
      }
    }

    if (oldVersion < 5) {
      // Migration v5 : disponibilité du fichier source (LOT G).
      // Colonne additive — aucune ligne supprimée, aucune donnée
      // existante modifiée ; le défaut 'unknown' marque les pistes
      // jamais vérifiées sans jamais les confondre avec 'missing'.
      final columns = await db.rawQuery('PRAGMA table_info(tracks)');
      final columnNames = columns.map((c) => c['name'] as String).toSet();
      if (!columnNames.contains('file_availability')) {
        await db.execute(
          "ALTER TABLE tracks ADD COLUMN file_availability TEXT DEFAULT 'unknown'",
        );
      }
    }
  }

  /// Close database connection
  Future<void> close() async {
    final opening = _databaseOpening;
    if (opening != null) {
      try {
        await opening;
      } catch (_) {
        // Preserve close semantics when an in-flight open failed.
      }
    }
    await _database?.close();
    _database = null;
    _databaseOpening = null;
  }

  /// =====================================================
  /// CRUD OPERATIONS FOR TRACKS
  /// =====================================================

  /// Inserts a track or updates the existing row with the same id.
  ///
  /// Deliberately avoids SQLite REPLACE: REPLACE deletes the conflicting row
  /// before inserting, which can activate ON DELETE CASCADE on dependent data.
  /// A path collision owned by a different id is rejected rather than
  /// destructively replacing that track.
  Future<int> insertTrack(Map<String, dynamic> track) async {
    final db = await database;
    return db.transaction((txn) async {
      final id = track['id'];
      final path = track['path'];

      final existingById = await txn.query(
        'tracks',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (existingById.isNotEmpty) {
        final updateValues = Map<String, dynamic>.from(track)
          ..remove('date_added')
          ..removeWhere((key, value) => value == null);
        // TrackDao uses an empty sentinel when it has no content digest.
        // Preserve a previously computed digest rather than erasing it.
        if (updateValues['file_hash'] == '') {
          updateValues.remove('file_hash');
        }
        return txn.update(
          'tracks',
          updateValues,
          where: 'id = ?',
          whereArgs: [id],
        );
      }

      final existingByPath = await txn.query(
        'tracks',
        columns: ['id'],
        where: 'path = ?',
        whereArgs: [path],
        limit: 1,
      );

      if (existingByPath.isNotEmpty) {
        throw StateError(
          'Track path is already assigned to a different track id; '
          'refusing a destructive replacement.',
        );
      }

      return txn.insert(
        'tracks',
        track,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    });
  }

  Future<int> updateTrack(String id, Map<String, dynamic> track) async {
    final db = await database;
    return await db.update('tracks', track, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteTrack(String id) async {
    final db = await database;
    return await db.delete('tracks', where: 'id = ?', whereArgs: [id]);
  }

  @override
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

  @override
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

  String _ftsQuery(String query) {
    return query
        .trim()
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .map((term) => '"${term.replaceAll('"', '""')}"*')
        .join(' AND ');
  }

  String _likePattern(String query) {
    final escape = String.fromCharCode(92);
    final escaped = query
        .replaceAll(escape, '$escape$escape')
        .replaceAll('%', '$escape%')
        .replaceAll('_', '${escape}_');
    return '%$escaped%';
  }

  Future<List<Map<String, dynamic>>> searchTracks(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return [];
    final db = await database;
    final ftsQuery = _ftsQuery(normalized);
    try {
      return await db.rawQuery(
        '''
        SELECT t.* FROM tracks t
        JOIN tracks_fts fts ON t.rowid = fts.rowid
        WHERE tracks_fts MATCH ?
        ORDER BY rank
      ''',
        [ftsQuery],
      );
    } on DatabaseException {
      final searchTerm = _likePattern(normalized);
      return db.rawQuery(
        r"SELECT * FROM tracks WHERE title LIKE ? ESCAPE char(92) "
        r"OR artist LIKE ? ESCAPE char(92) OR album LIKE ? ESCAPE char(92) "
        r"OR genre LIKE ? ESCAPE char(92) ORDER BY title",
        [searchTerm, searchTerm, searchTerm, searchTerm],
      );
    }
  }

  Future<List<Map<String, dynamic>>> searchPlaylists(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return [];
    final db = await database;
    final ftsQuery = _ftsQuery(normalized);
    try {
      return await db.rawQuery(
        '''
        SELECT p.* FROM playlists p
        JOIN playlists_fts fts ON p.rowid = fts.rowid
        WHERE playlists_fts MATCH ?
        ORDER BY rank
      ''',
        [ftsQuery],
      );
    } on DatabaseException {
      final searchTerm = _likePattern(normalized);
      return db.rawQuery(
        r"SELECT * FROM playlists WHERE name LIKE ? ESCAPE char(92) "
        r"OR description LIKE ? ESCAPE char(92) ORDER BY name",
        [searchTerm, searchTerm],
      );
    }
  }

  Future<List<Map<String, dynamic>>> searchLyrics(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return [];
    final db = await database;
    final ftsQuery = _ftsQuery(normalized);
    try {
      return await db.rawQuery(
        '''
        SELECT l.*, t.title, t.artist FROM lyrics l
        JOIN tracks t ON l.track_id = t.id
        JOIN lyrics_fts fts ON l.id = fts.rowid
        WHERE lyrics_fts MATCH ?
        ORDER BY rank
      ''',
        [ftsQuery],
      );
    } on DatabaseException {
      final searchTerm = _likePattern(normalized);
      return db.rawQuery(
        r'''
        SELECT l.*, t.title, t.artist FROM lyrics l
        JOIN tracks t ON l.track_id = t.id
        WHERE l.plain_text LIKE ? ESCAPE char(92)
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
    // Keep every track write on the non-destructive upsert path. A batch of
    // REPLACE statements could cascade-delete dependent records.
    for (final track in tracks) {
      await insertTrack(track);
    }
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
      WHERE file_hash IS NOT NULL AND file_hash <> '' AND file_hash IN (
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
    final id = const Uuid().v4();
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert('playlists', {
      'id': id,
      'name': name,
      'description': description,
      'type': type,
      'filter_criteria': filterCriteria,
      'date_created': now,
      'date_modified': now,
    }, conflictAlgorithm: ConflictAlgorithm.abort);

    return id;
  }

  Future<void> addTrackToPlaylist(
    String playlistId,
    String trackId, {
    int? position,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.transaction((txn) async {
      final existingLink = await txn.query(
        'playlist_tracks',
        columns: ['id'],
        where: 'playlist_id = ? AND track_id = ?',
        whereArgs: [playlistId, trackId],
        limit: 1,
      );

      if (existingLink.isEmpty) {
        var resolvedPosition = position;
        if (resolvedPosition == null) {
          final result = await txn.rawQuery(
            'SELECT MAX(position) AS max_pos FROM playlist_tracks '
            'WHERE playlist_id = ?',
            [playlistId],
          );
          resolvedPosition = (result.first['max_pos'] as int? ?? -1) + 1;
        }

        await txn.insert('playlist_tracks', {
          'playlist_id': playlistId,
          'track_id': trackId,
          'position': resolvedPosition,
          'date_added': now,
        }, conflictAlgorithm: ConflictAlgorithm.abort);
      }

      await _updatePlaylistStats(txn, playlistId, now);
    });
  }

  Future<void> _updatePlaylistStats(
    DatabaseExecutor executor,
    String playlistId,
    int modifiedAt,
  ) async {
    await executor.rawUpdate(
      '''
      UPDATE playlists
      SET track_count = (
            SELECT COUNT(*) FROM playlist_tracks WHERE playlist_id = ?
          ),
          duration_ms = (
            SELECT COALESCE(SUM(t.duration_ms), 0)
            FROM playlist_tracks pt
            JOIN tracks t ON pt.track_id = t.id
            WHERE pt.playlist_id = ?
          ),
          date_modified = ?
      WHERE id = ?
      ''',
      [playlistId, playlistId, modifiedAt, playlistId],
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

  /// Records a CONFIRMED playback start for [trackId].
  ///
  /// This is the « Écoutes » counter: it measures a confirmed start,
  /// NOT a listening duration. Call it only once playback actually
  /// started — never for a load failure. The increment and the
  /// timestamp update commit atomically.
  Future<void> recordPlayStart({
    required String trackId,
    int? playedAtMs,
  }) async {
    final db = await database;
    final now = playedAtMs ?? DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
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

  /// Inserts one listening-history row for a finished session.
  ///
  /// [durationListenedMs] must be the time actually listened — never
  /// the file's total duration. The row is skipped (and reported)
  /// when the track is absent from the tracks table, preserving
  /// referential integrity instead of failing noisily upstream.
  ///
  /// Returns true when the row was inserted.
  Future<bool> recordListeningSession({
    required String trackId,
    required int durationListenedMs,
    double? completionPercentage,
    String? context,
    bool shuffleEnabled = false,
    String? repeatMode,
    int? playedAtMs,
  }) async {
    final db = await database;
    final now = playedAtMs ?? DateTime.now().millisecondsSinceEpoch;
    return db.transaction((txn) async {
      final exists = await txn.query(
        'tracks',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [trackId],
        limit: 1,
      );
      if (exists.isEmpty) return false;

      await txn.insert('listening_history', {
        'track_id': trackId,
        'played_at': now,
        'duration_listened_ms': durationListenedMs,
        'completion_percentage': completionPercentage,
        'context': context,
        'shuffle_enabled': shuffleEnabled ? 1 : 0,
        'repeat_mode': repeatMode,
      });
      return true;
    });
  }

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

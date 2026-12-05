import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/media_track.dart';
import 'duplicate_detection_service.dart';
import '../../../utils/logger.dart';

/// Indexed media library entry with FTS data.
class IndexedEntry {
  final String trackId;
  final String searchText; // Concatenated search-friendly text
  final DateTime indexedAt;

  const IndexedEntry({
    required this.trackId,
    required this.searchText,
    required this.indexedAt,
  });
}

@Deprecated('Use MudooDatabase in lib/core/database/database_service.dart instead. This separate index database is deprecated in favor of the unified MudooDatabase.')
/// Local media library index with Full-Text Search (FTS).
///
/// Architecture:
///   1. Main table [media_tracks] — structured data per file
///   2. FTS table [media_tracks_fts] — tokenized search index
///   3. Hash index [media_hashes] — duplicate detection
///
/// All data stays on-device. No cloud dependency.
class MediaIndex {
  static final MediaIndex instance = MediaIndex._internal();
  factory MediaIndex() => instance;
  MediaIndex._internal();

  Database? _db;
  bool _initialized = false;

  static const String _dbName = 'mudoo_media_index.db';
  static const int _dbVersion = 1;

  /// Set the database instance for testing purposes.
  void setDatabaseForTesting(Database db) {
    _db = db;
    _initialized = true;
  }

  // ── Initialization ─────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;

    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

    _initialized = true;
    Logger.info('MediaIndex: initialized at $path');
  }

  Future<void> _onCreate(Database db, int version) async {
    // Main media tracks table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS media_tracks (
        id TEXT PRIMARY KEY,
        path TEXT NOT NULL UNIQUE,
        title TEXT,
        artist TEXT,
        album TEXT,
        album_artist TEXT,
        genre TEXT,
        composer TEXT,
        year INTEGER,
        duration_ms INTEGER NOT NULL DEFAULT 0,
        track_number INTEGER,
        disc_number INTEGER,
        bitrate INTEGER,
        sample_rate INTEGER,
        file_size_bytes INTEGER NOT NULL DEFAULT 0,
        file_extension TEXT NOT NULL,
        mime_type TEXT,
        last_modified INTEGER NOT NULL,
        indexed_at INTEGER NOT NULL,
        media_type TEXT NOT NULL DEFAULT 'music',
        index_status TEXT NOT NULL DEFAULT 'unindexed',
        file_hash TEXT NOT NULL,
        content_hash TEXT,
        fingerprint TEXT,
        has_embedded_art INTEGER NOT NULL DEFAULT 0,
        has_embedded_lyrics INTEGER NOT NULL DEFAULT 0,
        is_metadata_complete INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Full-text search virtual table
    await db.execute('''
      CREATE VIRTUAL TABLE IF NOT EXISTS media_tracks_fts
      USING fts4(
        id,
        title,
        artist,
        album,
        genre,
        composer
      )
    ''');

    // Hash index for fast duplicate lookup
    await db.execute('''
      CREATE TABLE IF NOT EXISTS media_hashes (
        file_hash TEXT PRIMARY KEY,
        track_id TEXT NOT NULL,
        path TEXT NOT NULL,
        FOREIGN KEY (track_id) REFERENCES media_tracks (id)
      )
    ''');

    // Duplicate groups persistence (Priority 2)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS duplicate_groups (
        id TEXT PRIMARY KEY,
        reason TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS duplicate_group_tracks (
        group_id TEXT NOT NULL,
        track_id TEXT NOT NULL,
        FOREIGN KEY (group_id) REFERENCES duplicate_groups (id) ON DELETE CASCADE,
        FOREIGN KEY (track_id) REFERENCES media_tracks (id) ON DELETE CASCADE,
        PRIMARY KEY (group_id, track_id)
      )
    ''');

    // Indexes for fast queries
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tracks_artist ON media_tracks(artist)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tracks_album ON media_tracks(album)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tracks_genre ON media_tracks(genre)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tracks_media_type ON media_tracks(media_type)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tracks_status ON media_tracks(index_status)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tracks_fingerprint ON media_tracks(fingerprint)',
    );

    Logger.info('MediaIndex: schema created');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Future migrations go here
    Logger.info('MediaIndex: upgraded $oldVersion → $newVersion');
  }

  // ── Insert / Update ────────────────────────────────────────

  /// Index (upsert) a single track.
  Future<void> indexTrack(MediaTrack track) async {
    _ensureInitialized();
    final db = _db!;

    await db.insert(
      'media_tracks',
      track.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // Update FTS index
    await db.execute('DELETE FROM media_tracks_fts WHERE id = ?', [track.id]);
    await db.insert('media_tracks_fts', {
      'id': track.id,
      'title': track.title ?? '',
      'artist': track.artist ?? '',
      'album': track.album ?? '',
      'genre': track.genre ?? '',
      'composer': track.composer ?? '',
    });

    // Update hash index
    await db.insert('media_hashes', {
      'file_hash': track.fileHash,
      'track_id': track.id,
      'path': track.path,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Alias for [indexTrack].
  Future<void> upsertTrack(MediaTrack track) => indexTrack(track);

  /// Batch index multiple tracks in a single transaction.
  Future<int> indexBatch(List<MediaTrack> tracks) async {
    _ensureInitialized();
    final db = _db!;
    int count = 0;

    await db.transaction((txn) async {
      for (final track in tracks) {
        await txn.insert(
          'media_tracks',
          track.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await txn.execute('DELETE FROM media_tracks_fts WHERE id = ?', [
          track.id,
        ]);
        await txn.insert('media_tracks_fts', {
          'id': track.id,
          'title': track.title ?? '',
          'artist': track.artist ?? '',
          'album': track.album ?? '',
          'genre': track.genre ?? '',
          'composer': track.composer ?? '',
        });
        await txn.insert('media_hashes', {
          'file_hash': track.fileHash,
          'track_id': track.id,
          'path': track.path,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        count++;
      }
    });

    Logger.info('MediaIndex: batch indexed $count tracks');
    return count;
  }

  // ── Full-Text Search ───────────────────────────────────────

  /// Search the library using FTS. Returns matching [MediaTrack] list.
  Future<List<MediaTrack>> search(String query, {int limit = 50}) async {
    _ensureInitialized();
    final db = _db!;
    final normalized = query.trim();
    if (normalized.isEmpty || normalized.length > 256) return [];

    final safeLimit = limit.clamp(1, 100).toInt();
    final ftsQuery = normalized
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .map((token) => '"${token.replaceAll('"', '""')}"*')
        .join(' AND ');
    if (ftsQuery.isEmpty) return [];

    try {
      final ftsResults = await db.rawQuery(
        '''
        SELECT mt.* FROM media_tracks mt
        INNER JOIN media_tracks_fts fts ON mt.id = fts.id
        WHERE media_tracks_fts MATCH ?
        LIMIT ?
        ''',
        [ftsQuery, safeLimit],
      );
      return ftsResults.map(MediaTrack.fromMap).toList();
    } catch (_) {
      final escaped = normalized.replaceAll('\\', '\\\\').replaceAll('%', '\\%').replaceAll('_', '\\_');
      final searchTerm = '%$escaped%';
      final results = await db.query(
        'media_tracks',
        where: "title LIKE ? ESCAPE '\\' OR artist LIKE ? ESCAPE '\\' OR album LIKE ? ESCAPE '\\' OR genre LIKE ? ESCAPE '\\' OR composer LIKE ? ESCAPE '\\'",
        whereArgs: [searchTerm, searchTerm, searchTerm, searchTerm, searchTerm],
        limit: safeLimit,
      );
      return results.map(MediaTrack.fromMap).toList();
    }
  }

  // ── Query methods ──────────────────────────────────────────

  /// Get all indexed tracks, optionally filtered by [mediaType].
  Future<List<MediaTrack>> getAll({
    MediaType? mediaType,
    String? orderBy,
    int? limit,
  }) async {
    _ensureInitialized();
    final db = _db!;

    String? where;
    List<Object?>? whereArgs;
    if (mediaType != null) {
      where = 'media_type = ?';
      whereArgs = [mediaType.name];
    }

    final rows = await db.query(
      'media_tracks',
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy ?? 'title ASC',
      limit: limit,
    );

    return rows.map(MediaTrack.fromMap).toList();
  }

  /// Get a single track by ID.
  Future<MediaTrack?> getById(String id) async {
    _ensureInitialized();
    final rows = await _db!.query(
      'media_tracks',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return null;
    return MediaTrack.fromMap(rows.first);
  }

  /// Get tracks by artist.
  Future<List<MediaTrack>> getByArtist(String artist, {int? limit}) async {
    _ensureInitialized();
    final rows = await _db!.query(
      'media_tracks',
      where: 'artist = ?',
      whereArgs: [artist],
      orderBy: 'album ASC, track_number ASC',
      limit: limit,
    );
    return rows.map(MediaTrack.fromMap).toList();
  }

  /// Get tracks by album.
  Future<List<MediaTrack>> getByAlbum(String album, {int? limit}) async {
    _ensureInitialized();
    final rows = await _db!.query(
      'media_tracks',
      where: 'album = ?',
      whereArgs: [album],
      orderBy: 'track_number ASC',
      limit: limit,
    );
    return rows.map(MediaTrack.fromMap).toList();
  }

  /// Get tracks by genre.
  Future<List<MediaTrack>> getByGenre(String genre, {int? limit}) async {
    _ensureInitialized();
    final rows = await _db!.query(
      'media_tracks',
      where: 'genre = ?',
      whereArgs: [genre],
      orderBy: 'title ASC',
      limit: limit,
    );
    return rows.map(MediaTrack.fromMap).toList();
  }

  /// Get all unique artists.
  Future<List<String>> getAllArtists() async {
    _ensureInitialized();
    final rows = await _db!.rawQuery(
      'SELECT DISTINCT artist FROM media_tracks WHERE artist IS NOT NULL ORDER BY artist ASC',
    );
    return rows.map((r) => r['artist'] as String).toList();
  }

  /// Get all unique albums.
  Future<List<String>> getAllAlbums() async {
    _ensureInitialized();
    final rows = await _db!.rawQuery(
      'SELECT DISTINCT album FROM media_tracks WHERE album IS NOT NULL ORDER BY album ASC',
    );
    return rows.map((r) => r['album'] as String).toList();
  }

  /// Get all unique genres.
  Future<List<String>> getAllGenres() async {
    _ensureInitialized();
    final rows = await _db!.rawQuery(
      'SELECT DISTINCT genre FROM media_tracks WHERE genre IS NOT NULL ORDER BY genre ASC',
    );
    return rows.map((r) => r['genre'] as String).toList();
  }

  // ── Duplicate detection ────────────────────────────────────

  /// Alias for [indexBatch].
  Future<int> upsertAll(List<MediaTrack> tracks) => indexBatch(tracks);

  /// Check if a file hash already exists in the index.
  Future<bool> isDuplicate(String fileHash) async {
    _ensureInitialized();
    final rows = await _db!.query(
      'media_hashes',
      where: 'file_hash = ?',
      whereArgs: [fileHash],
    );
    return rows.isNotEmpty;
  }

  /// Alias for [isDuplicate].
  Future<bool> hashExists(String fileHash) => isDuplicate(fileHash);

  /// Get all duplicate groups (same hash, multiple paths).
  Future<Map<String, List<String>>> getDuplicateGroups() async {
    _ensureInitialized();
    final rows = await _db!.rawQuery('''
      SELECT file_hash, GROUP_CONCAT(path, '|') as paths
      FROM media_hashes
      GROUP BY file_hash
      HAVING COUNT(*) > 1
      ''');
    final groups = <String, List<String>>{};
    for (final row in rows) {
      final hash = row['file_hash'] as String;
      final paths = (row['paths'] as String).split('|');
      groups[hash] = paths;
    }
    return groups;
  }

  // ── Smart query helpers (used by PlaylistService) ──────────

  /// Most-played tracks (ordered by play_count DESC).
  Future<List<MediaTrack>> getMostPlayed({int limit = 30}) async {
    _ensureInitialized();
    final rows = await _db!.query(
      'media_tracks',
      orderBy: 'play_count DESC',
      limit: limit,
    );
    return rows.map(MediaTrack.fromMap).toList();
  }

  /// Recently added tracks (ordered by indexed_at DESC).
  Future<List<MediaTrack>> getRecentlyAdded({int limit = 30}) async {
    _ensureInitialized();
    final rows = await _db!.query(
      'media_tracks',
      orderBy: 'indexed_at DESC',
      limit: limit,
    );
    return rows.map(MediaTrack.fromMap).toList();
  }

  /// Recently played tracks (ordered by last_modified DESC as proxy).
  Future<List<MediaTrack>> getRecentlyPlayed({int limit = 30}) async {
    _ensureInitialized();
    final rows = await _db!.query(
      'media_tracks',
      where: 'play_count > 0',
      orderBy: 'last_modified DESC',
      limit: limit,
    );
    return rows.map(MediaTrack.fromMap).toList();
  }

  /// Favorite tracks (play_count above the 75th percentile).
  Future<List<MediaTrack>> getFavorites({int limit = 30}) async {
    _ensureInitialized();
    final rows = await _db!.rawQuery(
      '''
      SELECT * FROM media_tracks
      WHERE play_count > (SELECT AVG(play_count) FROM media_tracks WHERE play_count > 0)
      ORDER BY play_count DESC
      LIMIT ?
      ''',
      [limit],
    );
    return rows.map(MediaTrack.fromMap).toList();
  }

  // ── Stats ──────────────────────────────────────────────────

  /// Get library statistics.
  Future<MediaIndexStats> getStats() async {
    _ensureInitialized();
    final db = _db!;

    final totalRows = await db.rawQuery(
      'SELECT COUNT(*) as c FROM media_tracks',
    );
    final total = totalRows.first['c'] as int? ?? 0;

    final indexedRows = await db.rawQuery(
      "SELECT COUNT(*) as c FROM media_tracks WHERE index_status = 'indexed'",
    );
    final indexed = indexedRows.first['c'] as int? ?? 0;

    final artistRows = await db.rawQuery(
      'SELECT COUNT(DISTINCT artist) as c FROM media_tracks',
    );
    final artists = artistRows.first['c'] as int? ?? 0;

    final albumRows = await db.rawQuery(
      'SELECT COUNT(DISTINCT album) as c FROM media_tracks',
    );
    final albums = albumRows.first['c'] as int? ?? 0;

    final genreRows = await db.rawQuery(
      'SELECT COUNT(DISTINCT genre) as c FROM media_tracks',
    );
    final genres = genreRows.first['c'] as int? ?? 0;

    final durationRows = await db.rawQuery(
      'SELECT SUM(duration_ms) as d FROM media_tracks',
    );
    final totalDurationMs = durationRows.first['d'] as int? ?? 0;

    final sizeRows = await db.rawQuery(
      'SELECT SUM(file_size_bytes) as s FROM media_tracks',
    );
    final totalSizeBytes = sizeRows.first['s'] as int? ?? 0;

    return MediaIndexStats(
      totalTracks: total,
      indexedTracks: indexed,
      uniqueArtists: artists,
      uniqueAlbums: albums,
      uniqueGenres: genres,
      totalDurationMs: totalDurationMs,
      totalSizeBytes: totalSizeBytes,
    );
  }

  // ── Delete ─────────────────────────────────────────────────

  /// Remove a track from the index.
  Future<void> removeTrack(String id) async {
    _ensureInitialized();
    await _db!.delete('media_tracks', where: 'id = ?', whereArgs: [id]);
    await _db!.execute('DELETE FROM media_tracks_fts WHERE id = ?', [id]);
    await _db!.delete('media_hashes', where: 'track_id = ?', whereArgs: [id]);
  }

  /// Clear the entire index.
  Future<void> clearAll() async {
    _ensureInitialized();
    await _db!.delete('media_tracks');
    await _db!.execute('DELETE FROM media_tracks_fts');
    await _db!.delete('media_hashes');
    await _db!.delete('duplicate_groups');
    Logger.info('MediaIndex: cleared all data');
  }

  // ── Duplicate Persistence Methods ─────────────────────────

  Future<void> saveDuplicateGroups(List<DuplicateGroup> groups) async {
    _ensureInitialized();
    final db = _db!;

    await db.transaction((txn) async {
      // Clear existing duplicates before refreshing
      await txn.delete('duplicate_groups');
      await txn.delete('duplicate_group_tracks');

      for (final group in groups) {
        await txn.insert('duplicate_groups', {
          'id': group.id,
          'reason': group.reason.name,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        });

        for (final track in group.tracks) {
          await txn.insert('duplicate_group_tracks', {
            'group_id': group.id,
            'track_id': track.id,
          });
        }
      }
    });
  }

  Future<List<Map<String, dynamic>>> getStoredDuplicateGroups() async {
    _ensureInitialized();
    return await _db!.query('duplicate_groups', orderBy: 'created_at DESC');
  }

  Future<List<MediaTrack>> getTracksForDuplicateGroup(String groupId) async {
    _ensureInitialized();
    final rows = await _db!.rawQuery('''
      SELECT mt.* FROM media_tracks mt
      INNER JOIN duplicate_group_tracks dgt ON mt.id = dgt.track_id
      WHERE dgt.group_id = ?
    ''', [groupId]);

    return rows.map(MediaTrack.fromMap).toList();
  }

  // ── Lifecycle ──────────────────────────────────────────────

  Future<void> close() async {
    await _db?.close();
    _db = null;
    _initialized = false;
  }

  void _ensureInitialized() {
    if (!_initialized || _db == null) {
      throw StateError('MediaIndex not initialized. Call initialize() first.');
    }
  }
}

/// Library index statistics snapshot.
class MediaIndexStats {
  final int totalTracks;
  final int indexedTracks;
  final int uniqueArtists;
  final int uniqueAlbums;
  final int uniqueGenres;
  final int totalDurationMs;
  final int totalSizeBytes;

  const MediaIndexStats({
    required this.totalTracks,
    required this.indexedTracks,
    required this.uniqueArtists,
    required this.uniqueAlbums,
    required this.uniqueGenres,
    required this.totalDurationMs,
    required this.totalSizeBytes,
  });

  double get indexProgress =>
      totalTracks > 0 ? indexedTracks / totalTracks : 0.0;

  String get formattedDuration {
    final d = Duration(milliseconds: totalDurationMs);
    return '${d.inHours}h ${d.inMinutes.remainder(60)}m';
  }

  String get formattedSize {
    final mb = totalSizeBytes / (1024 * 1024);
    if (mb > 1024) return '${(mb / 1024).toStringAsFixed(1)} GB';
    return '${mb.toStringAsFixed(0)} MB';
  }
}

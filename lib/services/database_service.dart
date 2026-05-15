import 'dart:async';
import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import '../models/audio_track.dart';
import '../models/music_classification.dart';
import '../core/logger.dart';

/// Local Database Service for Mudoo Music Player
/// SQLite-based persistent storage for all application data
///
/// Features:
/// - Audio track metadata storage
/// - Music classification data
/// - User preferences and settings
/// - Listening statistics
/// - Playlist management
/// - Search indexing
/// - Data migration support
class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;
  bool _isInitialized = false;
  static const String _databaseName = 'mudoo.db';
  static const int _databaseVersion = 2;

  // Table names
  static const String _tracksTable = 'tracks';
  static const String _classificationsTable = 'classifications';
  static const String _playlistsTable = 'playlists';
  static const String _playlistTracksTable = 'playlist_tracks';
  static const String _listeningStatsTable = 'listening_stats';
  static const String _userPreferencesTable = 'user_preferences';
  static const String _searchIndexTable = 'search_index';
  static const String _usersTable = 'users';
  static const String _favoritesTable = 'favorites';
  static const String _playbackHistoryTable = 'playback_history';

  /// Initialize the database — never throws, auto-recovers on corruption
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _openDatabase();
    } catch (e) {
      Logger.error('Database open failed, attempting recovery: $e');
      try {
        await _resetDatabase();
      } catch (e2) {
        Logger.error('Database recovery also failed — running in-memory: $e2');
        // Run app without persistent DB rather than crash
        _isInitialized = true;
      }
    }
  }

  /// Open database safely
  Future<void> _openDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, _databaseName);

    _database = await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

    _isInitialized = true;
    Logger.info('Database initialized successfully');
  }

  /// Delete and recreate the database (auto-recovery)
  Future<void> resetDatabase() async {
    await _resetDatabase();
  }

  Future<void> _resetDatabase() async {
    Logger.info('Resetting database...');
    try {
      if (_database != null) {
        await _database!.close();
        _database = null;
        _isInitialized = false;
      }
      final documentsDirectory = await getApplicationDocumentsDirectory();
      final path = join(documentsDirectory.path, _databaseName);
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
        Logger.info('Corrupted database deleted');
      }
      await _openDatabase();
      Logger.info('Database reset and recreated successfully');
    } catch (e) {
      Logger.error('Database reset failed: $e');
      rethrow;
    }
  }

  /// Get database instance
  Database? getDatabase() => _database;

  /// Create database tables
  Future<void> _onCreate(Database db, int version) async {
    Logger.info('Creating database tables');

    // Create tracks table
    await db.execute('''
      CREATE TABLE $_tracksTable (
        id TEXT PRIMARY KEY,
        path TEXT NOT NULL UNIQUE,
        title TEXT NOT NULL,
        artist TEXT NOT NULL,
        album TEXT,
        album_artist TEXT,
        duration_ms INTEGER NOT NULL,
        track_number INTEGER,
        track_total INTEGER,
        year INTEGER,
        genre TEXT,
        composer TEXT,
        comment TEXT,
        lyrics TEXT,
        bitrate INTEGER,
        sample_rate INTEGER,
        file_size INTEGER,
        last_modified INTEGER,
        album_art_path TEXT,
        has_embedded_art INTEGER DEFAULT 0,
        language TEXT,
        language_confidence REAL DEFAULT 0.0,
        created_at INTEGER DEFAULT (strftime('%s', 'now')),
        updated_at INTEGER DEFAULT (strftime('%s', 'now'))
      )
    ''');

    // Create classifications table
    await db.execute('''
      CREATE TABLE $_classificationsTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        track_id TEXT NOT NULL,
        genre TEXT NOT NULL,
        language TEXT NOT NULL,
        confidence REAL DEFAULT 0.0,
        source TEXT NOT NULL DEFAULT 'automatic',
        classified_at INTEGER DEFAULT (strftime('%s', 'now')),
        FOREIGN KEY (track_id) REFERENCES $_tracksTable (id) ON DELETE CASCADE
      )
    ''');

    // Create playlists table
    await db.execute('''
      CREATE TABLE $_playlistsTable (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        cover_image_path TEXT,
        track_count INTEGER DEFAULT 0,
        total_duration INTEGER DEFAULT 0,
        created_at INTEGER DEFAULT (strftime('%s', 'now')),
        updated_at INTEGER DEFAULT (strftime('%s', 'now'))
      )
    ''');

    // Create playlist tracks junction table
    await db.execute('''
      CREATE TABLE $_playlistTracksTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        playlist_id TEXT NOT NULL,
        track_id TEXT NOT NULL,
        position INTEGER NOT NULL,
        added_at INTEGER DEFAULT (strftime('%s', 'now')),
        FOREIGN KEY (playlist_id) REFERENCES $_playlistsTable (id) ON DELETE CASCADE,
        FOREIGN KEY (track_id) REFERENCES $_tracksTable (id) ON DELETE CASCADE,
        UNIQUE(playlist_id, position)
      )
    ''');

    // Create listening statistics table
    await db.execute('''
      CREATE TABLE $_listeningStatsTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        track_id TEXT NOT NULL,
        play_count INTEGER DEFAULT 0,
        last_played INTEGER,
        total_play_time INTEGER DEFAULT 0,
        favorite INTEGER DEFAULT 0,
        created_at INTEGER DEFAULT (strftime('%s', 'now')),
        updated_at INTEGER DEFAULT (strftime('%s', 'now')),
        FOREIGN KEY (track_id) REFERENCES $_tracksTable (id) ON DELETE CASCADE
      )
    ''');

    // Create user preferences table
    await db.execute('''
      CREATE TABLE $_userPreferencesTable (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        type TEXT NOT NULL DEFAULT 'string',
        updated_at INTEGER DEFAULT (strftime('%s', 'now'))
      )
    ''');

    // Create search index table
    await db.execute('''
      CREATE TABLE $_searchIndexTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        track_id TEXT NOT NULL,
        content TEXT NOT NULL,
        weight REAL DEFAULT 1.0,
        created_at INTEGER DEFAULT (strftime('%s', 'now')),
        FOREIGN KEY (track_id) REFERENCES $_tracksTable (id) ON DELETE CASCADE
      )
    ''');

    // Create users table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_usersTable (
        id TEXT PRIMARY KEY,
        name TEXT,
        email TEXT,
        avatar TEXT,
        created_at INTEGER DEFAULT (strftime('%s', 'now')),
        updated_at INTEGER DEFAULT (strftime('%s', 'now'))
      )
    ''');

    // Create favorites table (dedicated — timestamp of when favorited)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_favoritesTable (
        id TEXT PRIMARY KEY,
        track_id TEXT NOT NULL,
        created_at INTEGER DEFAULT (strftime('%s', 'now')),
        FOREIGN KEY (track_id) REFERENCES $_tracksTable (id) ON DELETE CASCADE
      )
    ''');

    // Create playback_history table (per-play event log)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_playbackHistoryTable (
        id TEXT PRIMARY KEY,
        track_id TEXT NOT NULL,
        played_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
        duration_played INTEGER DEFAULT 0,
        FOREIGN KEY (track_id) REFERENCES $_tracksTable (id) ON DELETE CASCADE
      )
    ''');

    // Create indexes for performance
    await _createIndexes(db);

    Logger.info('All database tables created successfully');
  }

  /// Create database indexes
  Future<void> _createIndexes(Database db) async {
    // Tracks table indexes
    await db.execute('CREATE INDEX idx_tracks_title ON $_tracksTable (title)');
    await db.execute(
      'CREATE INDEX idx_tracks_artist ON $_tracksTable (artist)',
    );
    await db.execute('CREATE INDEX idx_tracks_album ON $_tracksTable (album)');
    await db.execute('CREATE INDEX idx_tracks_genre ON $_tracksTable (genre)');
    await db.execute(
      'CREATE INDEX idx_tracks_language ON $_tracksTable (language)',
    );
    await db.execute(
      'CREATE INDEX idx_tracks_artist_album ON $_tracksTable (artist, album)',
    );

    // Classifications table indexes
    await db.execute(
      'CREATE INDEX idx_classifications_genre ON $_classificationsTable (genre)',
    );
    await db.execute(
      'CREATE INDEX idx_classifications_language ON $_classificationsTable (language)',
    );
    await db.execute(
      'CREATE INDEX idx_classifications_genre_language ON $_classificationsTable (genre, language)',
    );

    // Playlist tracks indexes
    await db.execute(
      'CREATE INDEX idx_playlist_tracks_playlist ON $_playlistTracksTable (playlist_id)',
    );
    await db.execute(
      'CREATE INDEX idx_playlist_tracks_position ON $_playlistTracksTable (playlist_id, position)',
    );

    // Listening stats indexes
    await db.execute(
      'CREATE INDEX idx_listening_stats_play_count ON $_listeningStatsTable (play_count DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_listening_stats_last_played ON $_listeningStatsTable (last_played DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_listening_stats_favorite ON $_listeningStatsTable (favorite)',
    );

    // Search index - regular index only (FTS5 not available on Android)
    await db.execute(
      'CREATE INDEX idx_search_content ON $_searchIndexTable (content)',
    );
    // Note: FTS5 virtual table removed - Android SQLite doesn't support it
    // Search functionality uses standard LIKE queries instead

    Logger.info('Database indexes created successfully');
  }

  /// Upgrade database schema
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    Logger.info('Upgrading database from version $oldVersion to $newVersion');

    if (oldVersion < 2) {
      // v1 → v2: add users, favorites, playback_history tables
      await db.execute('''
        CREATE TABLE IF NOT EXISTS $_usersTable (
          id TEXT PRIMARY KEY,
          name TEXT,
          email TEXT,
          avatar TEXT,
          created_at INTEGER DEFAULT (strftime('%s', 'now')),
          updated_at INTEGER DEFAULT (strftime('%s', 'now'))
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS $_favoritesTable (
          id TEXT PRIMARY KEY,
          track_id TEXT NOT NULL,
          created_at INTEGER DEFAULT (strftime('%s', 'now')),
          FOREIGN KEY (track_id) REFERENCES $_tracksTable (id) ON DELETE CASCADE
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS $_playbackHistoryTable (
          id TEXT PRIMARY KEY,
          track_id TEXT NOT NULL,
          played_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
          duration_played INTEGER DEFAULT 0,
          FOREIGN KEY (track_id) REFERENCES $_tracksTable (id) ON DELETE CASCADE
        )
      ''');

      // Migrate favorites: copy is_favorite=1 rows from tracks to favorites table
      await db.rawQuery('''
        INSERT OR IGNORE INTO $_favoritesTable (id, track_id, created_at)
        SELECT 'fav_' || id, id, strftime('%s', 'now') * 1000
        FROM $_tracksTable WHERE is_favorite = 1
      ''');

      Logger.info(
        'DB migration v1→v2 complete: users, favorites, playback_history added',
      );
    }
  }

  // ========== TRACK OPERATIONS ==========

  /// Insert or update a track
  Future<void> insertOrUpdateTrack(AudioTrack track) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      await _database!.insert(
        _tracksTable,
        _trackToMap(track),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // Update search index
      await _updateSearchIndex(track);

      Logger.debug('Track inserted/updated: ${track.title}');
    } catch (e) {
      Logger.error('Failed to insert/update track: $e');
    }
  }

  /// Get a track by ID
  Future<AudioTrack?> getTrack(String id) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return null;

    try {
      final maps = await _database!.query(
        _tracksTable,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (maps.isNotEmpty) {
        return _mapToTrack(maps.first);
      }
      return null;
    } catch (e) {
      Logger.error('Failed to get track: $e');
      return null;
    }
  }

  /// Get all tracks
  Future<List<AudioTrack>> getAllTracks({int? limit, int? offset}) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final maps = await _database!.query(
        _tracksTable,
        orderBy: 'title ASC',
        limit: limit,
        offset: offset,
      );

      return maps.map(_mapToTrack).toList();
    } catch (e) {
      Logger.error('Failed to get all tracks: $e');
      return [];
    }
  }

  /// Search tracks
  Future<List<AudioTrack>> searchTracks(String query, {int limit = 50}) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final maps = await _database!.rawQuery(
        '''
        SELECT t.* FROM $_tracksTable t
        WHERE t.title LIKE ? OR t.artist LIKE ? OR t.album LIKE ?
        ORDER BY 
          CASE 
            WHEN t.title LIKE ? THEN 1
            WHEN t.artist LIKE ? THEN 2
            ELSE 3
          END,
          t.title ASC
        LIMIT ?
      ''',
        ['%$query%', '%$query%', '%$query%', '$query%', '$query%', limit],
      );

      return maps.map(_mapToTrack).toList();
    } catch (e) {
      Logger.error('Failed to search tracks: $e');
      return [];
    }
  }

  /// Delete a track
  Future<void> deleteTrack(String id) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      await _database!.delete(_tracksTable, where: 'id = ?', whereArgs: [id]);

      Logger.debug('Track deleted: $id');
    } catch (e) {
      Logger.error('Failed to delete track: $e');
    }
  }

  // ========== CLASSIFICATION OPERATIONS ==========

  /// Save track classification
  Future<void> saveClassification(
    String trackId,
    MusicCategory category,
  ) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      await _database!.insert(_classificationsTable, {
        'track_id': trackId,
        'genre': category.genre.name,
        'language': category.language.name,
        'confidence': category.confidence,
        'source': category.source.name,
        'classified_at':
            category.classifiedAt?.millisecondsSinceEpoch ??
            DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      Logger.debug('Classification saved for track: $trackId');
    } catch (e) {
      Logger.error('Failed to save classification: $e');
    }
  }

  /// Get track classification
  Future<MusicCategory?> getClassification(String trackId) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return null;

    try {
      final maps = await _database!.query(
        _classificationsTable,
        where: 'track_id = ?',
        whereArgs: [trackId],
        limit: 1,
      );

      if (maps.isNotEmpty) {
        return _mapToClassification(maps.first);
      }
      return null;
    } catch (e) {
      Logger.error('Failed to get classification: $e');
      return null;
    }
  }

  /// Get tracks by genre
  Future<List<AudioTrack>> getTracksByGenre(
    MusicGenre genre, {
    int limit = 100,
  }) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final maps = await _database!.rawQuery(
        '''
        SELECT t.* FROM $_tracksTable t
        INNER JOIN $_classificationsTable c ON t.id = c.track_id
        WHERE c.genre = ?
        ORDER BY t.title ASC
        LIMIT ?
      ''',
        [genre.name, limit],
      );

      return maps.map(_mapToTrack).toList();
    } catch (e) {
      Logger.error('Failed to get tracks by genre: $e');
      return [];
    }
  }

  // ========== PLAYLIST OPERATIONS ==========

  /// Create a new playlist
  Future<String> createPlaylist(String name, {String? description}) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return '';

    try {
      final playlistId = DateTime.now().millisecondsSinceEpoch.toString();

      await _database!.insert(_playlistsTable, {
        'id': playlistId,
        'name': name,
        'description': description,
      });

      Logger.debug('Playlist created: $name');
      return playlistId;
    } catch (e) {
      Logger.error('Failed to create playlist: $e');
      return '';
    }
  }

  /// Add track to playlist
  Future<void> addTrackToPlaylist(String playlistId, String trackId) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      // Get current max position
      final result = await _database!.rawQuery(
        '''
        SELECT MAX(position) as max_pos FROM $_playlistTracksTable 
        WHERE playlist_id = ?
      ''',
        [playlistId],
      );

      final position = (result.first['max_pos'] as int? ?? 0) + 1;

      await _database!.insert(_playlistTracksTable, {
        'playlist_id': playlistId,
        'track_id': trackId,
        'position': position,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      // Update playlist track count
      await _updatePlaylistTrackCount(playlistId);

      Logger.debug('Track added to playlist: $trackId');
    } catch (e) {
      Logger.error('Failed to add track to playlist: $e');
    }
  }

  /// Get playlist tracks
  Future<List<AudioTrack>> getPlaylistTracks(String playlistId) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final maps = await _database!.rawQuery(
        '''
        SELECT t.* FROM $_tracksTable t
        INNER JOIN $_playlistTracksTable pt ON t.id = pt.track_id
        WHERE pt.playlist_id = ?
        ORDER BY pt.position ASC
      ''',
        [playlistId],
      );

      return maps.map(_mapToTrack).toList();
    } catch (e) {
      Logger.error('Failed to get playlist tracks: $e');
      return [];
    }
  }

  // ========== LISTENING STATS OPERATIONS ==========

  /// Increment play count
  Future<void> incrementPlayCount(String trackId) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      await _database!.rawQuery(
        '''
        INSERT OR REPLACE INTO $_listeningStatsTable 
        (track_id, play_count, last_played, updated_at)
        VALUES (?, 
          COALESCE((SELECT play_count FROM $_listeningStatsTable WHERE track_id = ?), 0) + 1,
          ?,
          strftime('%s', 'now')
        )
      ''',
        [trackId, trackId, DateTime.now().millisecondsSinceEpoch],
      );

      Logger.debug('Play count incremented for track: $trackId');
    } catch (e) {
      Logger.error('Failed to increment play count: $e');
    }
  }

  /// Get most played tracks
  Future<List<AudioTrackWithStats>> getMostPlayedTracks({
    int limit = 20,
  }) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final maps = await _database!.rawQuery(
        '''
        SELECT t.*, ls.play_count, ls.last_played
        FROM $_tracksTable t
        INNER JOIN $_listeningStatsTable ls ON t.id = ls.track_id
        ORDER BY ls.play_count DESC, ls.last_played DESC
        LIMIT ?
      ''',
        [limit],
      );

      return maps
          .map(
            (map) => AudioTrackWithStats(
              track: _mapToTrack(map),
              playCount: map['play_count'] as int,
              lastPlayed: map['last_played'] != null
                  ? DateTime.fromMillisecondsSinceEpoch(
                      map['last_played'] as int,
                    )
                  : null,
            ),
          )
          .toList();
    } catch (e) {
      Logger.error('Failed to get most played tracks: $e');
      return [];
    }
  }

  // ========== UTILITY METHODS ==========

  /// Update search index for a track
  Future<void> _updateSearchIndex(AudioTrack track) async {
    if (_database == null) return;

    try {
      final content =
          '${track.title} ${track.artist} ${track.album} ${track.genre ?? ''}';

      await _database!.insert(_searchIndexTable, {
        'track_id': track.id,
        'content': content.toLowerCase(),
        'weight': 1.0,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      Logger.error('Failed to update search index: $e');
    }
  }

  /// Update playlist track count
  Future<void> _updatePlaylistTrackCount(String playlistId) async {
    if (_database == null) return;

    try {
      await _database!.rawQuery(
        '''
        UPDATE $_playlistsTable 
        SET track_count = (
          SELECT COUNT(*) FROM $_playlistTracksTable 
          WHERE playlist_id = ?
        ),
        updated_at = strftime('%s', 'now')
        WHERE id = ?
      ''',
        [playlistId, playlistId],
      );
    } catch (e) {
      Logger.error('Failed to update playlist track count: $e');
    }
  }

  /// Convert AudioTrack to Map
  Map<String, dynamic> _trackToMap(AudioTrack track) {
    return {
      'id': track.id,
      'path': track.path,
      'title': track.title,
      'artist': track.artist,
      'album': track.album,
      'album_artist': track.albumArtist,
      'duration_ms': track.durationMs,
      'track_number': track.trackNumber,
      'track_total': track.trackTotal,
      'year': track.year,
      'genre': track.genre,
      'composer': track.composer,
      'comment': track.comment,
      'lyrics': track.lyrics,
      'bitrate': track.bitrate,
      'sample_rate': track.sampleRate,
      'file_size': track.fileSize,
      'last_modified': track.lastModified?.millisecondsSinceEpoch,
      'album_art_path': track.albumArtPath,
      'has_embedded_art': track.hasEmbeddedArt ? 1 : 0,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    };
  }

  /// Convert Map to AudioTrack
  AudioTrack _mapToTrack(Map<String, dynamic> map) {
    return AudioTrack(
      id: map['id'] as String,
      path: map['path'] as String,
      title: map['title'] as String,
      artist: map['artist'] as String,
      album: map['album'] as String? ?? 'Unknown Album',
      albumArtist: map['album_artist'] as String?,
      durationMs: map['duration_ms'] as int,
      trackNumber: map['track_number'] as int?,
      trackTotal: map['track_total'] as int?,
      year: map['year'] as int?,
      genre: map['genre'] as String?,
      composer: map['composer'] as String?,
      comment: map['comment'] as String?,
      lyrics: map['lyrics'] as String?,
      bitrate: map['bitrate'] as int?,
      sampleRate: map['sample_rate'] as int?,
      fileSize: map['file_size'] as int?,
      lastModified: map['last_modified'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['last_modified'] as int)
          : null,
      albumArtPath: map['album_art_path'] as String?,
      hasEmbeddedArt: (map['has_embedded_art'] as int? ?? 0) == 1,
      language: map['language'] as String?,
      languageConfidence: map['language_confidence'] as double?,
    );
  }

  /// Convert Map to MusicCategory
  MusicCategory _mapToClassification(Map<String, dynamic> map) {
    return MusicCategory(
      genre: MusicGenre.values.firstWhere((g) => g.name == map['genre']),
      language: MusicLanguage.values.firstWhere(
        (l) => l.name == map['language'],
      ),
      confidence: map['confidence'] as double,
      source: ClassificationSource.values.firstWhere(
        (s) => s.name == map['source'],
      ),
      classifiedAt: map['classified_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['classified_at'] as int)
          : null,
    );
  }

  // ========== USERS OPERATIONS ==========

  /// Insert or update the current user profile
  Future<void> upsertUser(Map<String, dynamic> user) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      await _database!.insert(_usersTable, {
        ...user,
        'updated_at': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      Logger.debug('User upserted: ${user['id']}');
    } catch (e) {
      Logger.error('Failed to upsert user: $e');
    }
  }

  /// Get user by id
  Future<Map<String, dynamic>?> getUser(String id) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return null;

    try {
      final rows = await _database!.query(
        _usersTable,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      return rows.isEmpty ? null : rows.first;
    } catch (e) {
      Logger.error('Failed to get user: $e');
      return null;
    }
  }

  /// Get the first stored user (single-user app)
  Future<Map<String, dynamic>?> getCurrentUser() async {
    if (!_isInitialized) await initialize();
    if (_database == null) return null;

    try {
      final rows = await _database!.query(
        _usersTable,
        orderBy: 'created_at DESC',
        limit: 1,
      );
      return rows.isEmpty ? null : rows.first;
    } catch (e) {
      Logger.error('Failed to get current user: $e');
      return null;
    }
  }

  /// Delete user
  Future<void> deleteUser(String id) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      await _database!.delete(_usersTable, where: 'id = ?', whereArgs: [id]);
      Logger.debug('User deleted: $id');
    } catch (e) {
      Logger.error('Failed to delete user: $e');
    }
  }

  // ========== FAVORITES OPERATIONS ==========

  /// Add track to favorites (dedicated table)
  Future<void> addFavorite(String trackId) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      final id = 'fav_$trackId';
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      await _database!.insert(_favoritesTable, {
        'id': id,
        'track_id': trackId,
        'created_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      // Keep the legacy is_favorite column in sync
      await _database!.rawQuery(
        'UPDATE $_tracksTable SET is_favorite = 1 WHERE id = ?',
        [trackId],
      );
      Logger.debug('Favorite added: $trackId');
    } catch (e) {
      Logger.error('Failed to add favorite: $e');
    }
  }

  /// Remove track from favorites
  Future<void> removeFavorite(String trackId) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      await _database!.delete(
        _favoritesTable,
        where: 'track_id = ?',
        whereArgs: [trackId],
      );
      // Keep the legacy is_favorite column in sync
      await _database!.rawQuery(
        'UPDATE $_tracksTable SET is_favorite = 0 WHERE id = ?',
        [trackId],
      );
      Logger.debug('Favorite removed: $trackId');
    } catch (e) {
      Logger.error('Failed to remove favorite: $e');
    }
  }

  /// Toggle favorite status for a track
  Future<bool> toggleFavoriteDb(String trackId) async {
    final already = await isFavorite(trackId);
    if (already) {
      await removeFavorite(trackId);
      return false;
    } else {
      await addFavorite(trackId);
      return true;
    }
  }

  /// Check if a track is favorited
  Future<bool> isFavorite(String trackId) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return false;

    try {
      final rows = await _database!.query(
        _favoritesTable,
        columns: ['id'],
        where: 'track_id = ?',
        whereArgs: [trackId],
        limit: 1,
      );
      return rows.isNotEmpty;
    } catch (e) {
      Logger.error('Failed to check favorite: $e');
      return false;
    }
  }

  /// Get all favorite track IDs
  Future<List<String>> getFavoriteTrackIds() async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final rows = await _database!.query(
        _favoritesTable,
        columns: ['track_id'],
        orderBy: 'created_at DESC',
      );
      return rows.map((r) => r['track_id'] as String).toList();
    } catch (e) {
      Logger.error('Failed to get favorite track ids: $e');
      return [];
    }
  }

  /// Get full track records for all favorites
  Future<List<AudioTrack>> getFavoriteTracksDb({int limit = 200}) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final maps = await _database!.rawQuery(
        '''
        SELECT t.* FROM $_tracksTable t
        INNER JOIN $_favoritesTable f ON t.id = f.track_id
        ORDER BY f.created_at DESC
        LIMIT ?
        ''',
        [limit],
      );
      return maps.map(_mapToTrack).toList();
    } catch (e) {
      Logger.error('Failed to get favorite tracks: $e');
      return [];
    }
  }

  // ========== PLAYBACK HISTORY OPERATIONS ==========

  /// Record a play event in playback_history
  Future<void> recordPlaybackEvent({
    required String trackId,
    int durationPlayedMs = 0,
  }) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      final id = '${trackId}_${DateTime.now().millisecondsSinceEpoch}';
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      await _database!.insert(_playbackHistoryTable, {
        'id': id,
        'track_id': trackId,
        'played_at': now,
        'duration_played': durationPlayedMs,
      });

      // Also update the aggregated listening_stats
      await incrementPlayCount(trackId);

      Logger.debug('Playback recorded for track: $trackId');
    } catch (e) {
      Logger.error('Failed to record playback event: $e');
    }
  }

  /// Get recent playback events (newest first)
  Future<List<Map<String, dynamic>>> getPlaybackHistory({
    int limit = 100,
    String? trackId,
  }) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      if (trackId != null) {
        return await _database!.query(
          _playbackHistoryTable,
          where: 'track_id = ?',
          whereArgs: [trackId],
          orderBy: 'played_at DESC',
          limit: limit,
        );
      }
      return await _database!.rawQuery(
        '''
        SELECT ph.*, t.title, t.artist, t.album, t.album_art_path
        FROM $_playbackHistoryTable ph
        JOIN $_tracksTable t ON ph.track_id = t.id
        ORDER BY ph.played_at DESC
        LIMIT ?
        ''',
        [limit],
      );
    } catch (e) {
      Logger.error('Failed to get playback history: $e');
      return [];
    }
  }

  /// Get recently played unique tracks (deduplicated)
  Future<List<AudioTrack>> getRecentlyPlayedUnique({int limit = 50}) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final maps = await _database!.rawQuery(
        '''
        SELECT t.*, MAX(ph.played_at) as last_play
        FROM $_tracksTable t
        INNER JOIN $_playbackHistoryTable ph ON t.id = ph.track_id
        GROUP BY t.id
        ORDER BY last_play DESC
        LIMIT ?
        ''',
        [limit],
      );
      return maps.map(_mapToTrack).toList();
    } catch (e) {
      Logger.error('Failed to get recently played unique: $e');
      return [];
    }
  }

  /// Count total play events for a track
  Future<int> getPlayEventCount(String trackId) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return 0;

    try {
      final result = await _database!.rawQuery(
        'SELECT COUNT(*) as cnt FROM $_playbackHistoryTable WHERE track_id = ?',
        [trackId],
      );
      return (result.first['cnt'] as int?) ?? 0;
    } catch (e) {
      Logger.error('Failed to get play event count: $e');
      return 0;
    }
  }

  /// Clear all playback history
  Future<void> clearPlaybackHistory() async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      await _database!.delete(_playbackHistoryTable);
      Logger.info('Playback history cleared');
    } catch (e) {
      Logger.error('Failed to clear playback history: $e');
    }
  }

  // ========== USER PREFERENCES OPERATIONS ==========

  /// Persist a typed preference to the user_preferences table.
  Future<void> setDbPreference(String key, dynamic value) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    final String type;
    final String stringValue;
    if (value is bool) {
      type = 'bool';
      stringValue = value ? '1' : '0';
    } else if (value is int) {
      type = 'int';
      stringValue = value.toString();
    } else if (value is double) {
      type = 'double';
      stringValue = value.toString();
    } else {
      type = 'string';
      stringValue = value.toString();
    }

    try {
      await _database!.insert(_userPreferencesTable, {
        'key': key,
        'value': stringValue,
        'type': type,
        'updated_at': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      Logger.error('Failed to set db preference $key: $e');
    }
  }

  /// Read a typed preference. Returns null if not found.
  Future<T?> getDbPreference<T>(String key, {T? defaultValue}) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return defaultValue;

    try {
      final rows = await _database!.query(
        _userPreferencesTable,
        where: 'key = ?',
        whereArgs: [key],
        limit: 1,
      );
      if (rows.isEmpty) return defaultValue;
      final row = rows.first;
      final raw = row['value'] as String;
      final type = row['type'] as String;
      dynamic parsed;
      switch (type) {
        case 'bool':
          parsed = raw == '1';
        case 'int':
          parsed = int.tryParse(raw);
        case 'double':
          parsed = double.tryParse(raw);
        default:
          parsed = raw;
      }
      return parsed as T? ?? defaultValue;
    } catch (e) {
      Logger.error('Failed to get db preference $key: $e');
      return defaultValue;
    }
  }

  /// Delete a preference entry.
  Future<void> deleteDbPreference(String key) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;
    try {
      await _database!.delete(
        _userPreferencesTable,
        where: 'key = ?',
        whereArgs: [key],
      );
    } catch (e) {
      Logger.error('Failed to delete db preference $key: $e');
    }
  }

  /// Get all stored preferences as a map.
  Future<Map<String, dynamic>> getAllDbPreferences() async {
    if (!_isInitialized) await initialize();
    if (_database == null) return {};
    try {
      final rows = await _database!.query(_userPreferencesTable);
      final result = <String, dynamic>{};
      for (final row in rows) {
        final key = row['key'] as String;
        final raw = row['value'] as String;
        final type = row['type'] as String;
        switch (type) {
          case 'bool':
            result[key] = raw == '1';
          case 'int':
            result[key] = int.tryParse(raw);
          case 'double':
            result[key] = double.tryParse(raw);
          default:
            result[key] = raw;
        }
      }
      return result;
    } catch (e) {
      Logger.error('Failed to get all db preferences: $e');
      return {};
    }
  }

  /// Close database connection
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
      _isInitialized = false;
      Logger.info('Database connection closed');
    }
  }

  // ========== LANGUAGE OPERATIONS ==========

  /// Update track language
  Future<void> updateTrackLanguage(
    String trackId,
    String language,
    double confidence,
  ) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      await _database!.update(
        _tracksTable,
        {
          'language': language,
          'language_confidence': confidence,
          'updated_at': DateTime.now().millisecondsSinceEpoch ~/ 1000,
        },
        where: 'id = ?',
        whereArgs: [trackId],
      );
      Logger.debug(
        'Updated language for track $trackId: $language ($confidence)',
      );
    } catch (e) {
      Logger.error('Failed to update track language: $e');
    }
  }

  /// Get tracks by language
  Future<List<AudioTrack>> getTracksByLanguage(
    String language, {
    int limit = 100,
  }) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final maps = await _database!.query(
        _tracksTable,
        where: 'language = ?',
        whereArgs: [language],
        limit: limit,
        orderBy: 'title ASC',
      );
      return maps.map(_mapToTrack).toList();
    } catch (e) {
      Logger.error('Failed to get tracks by language: $e');
      return [];
    }
  }

  /// Get tracks with unknown language
  Future<List<AudioTrack>> getTracksWithUnknownLanguage({
    int limit = 100,
  }) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final maps = await _database!.query(
        _tracksTable,
        where: 'language IS NULL OR language = ?',
        whereArgs: ['unknown'],
        limit: limit,
      );
      return maps.map(_mapToTrack).toList();
    } catch (e) {
      Logger.error('Failed to get tracks with unknown language: $e');
      return [];
    }
  }

  /// Get tracks pending language analysis (low confidence or null)
  Future<List<AudioTrack>> getTracksPendingLanguageAnalysis({
    int limit = 50,
  }) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final maps = await _database!.query(
        _tracksTable,
        where: 'language IS NULL OR language = ? OR language_confidence < ?',
        whereArgs: ['unknown', 0.65],
        limit: limit,
      );
      return maps.map(_mapToTrack).toList();
    } catch (e) {
      Logger.error('Failed to get pending tracks: $e');
      return [];
    }
  }

  /// Update a specific track field
  Future<void> updateTrackField(
    String trackId,
    String field,
    dynamic value,
  ) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      await _database!.update(
        _tracksTable,
        {
          field: value,
          'updated_at': DateTime.now().millisecondsSinceEpoch ~/ 1000,
        },
        where: 'id = ?',
        whereArgs: [trackId],
      );
    } catch (e) {
      Logger.error('Failed to update track field: $e');
    }
  }

  /// Reset all language data
  Future<void> resetAllLanguages() async {
    if (!_isInitialized) await initialize();
    if (_database == null) return;

    try {
      await _database!.update(_tracksTable, {
        'language': null,
        'language_confidence': 0.0,
      });
      Logger.info('Reset all language data');
    } catch (e) {
      Logger.error('Failed to reset languages: $e');
    }
  }

  /// Get database statistics
  Future<Map<String, int>> getDatabaseStats() async {
    if (!_isInitialized) await initialize();
    if (_database == null) return {};

    try {
      final stats = <String, int>{};

      // Count tracks
      final trackCount =
          Sqflite.firstIntValue(
            await _database!.rawQuery('SELECT COUNT(*) FROM $_tracksTable'),
          ) ??
          0;
      stats['tracks'] = trackCount;

      // Count playlists
      final playlistCount =
          Sqflite.firstIntValue(
            await _database!.rawQuery('SELECT COUNT(*) FROM $_playlistsTable'),
          ) ??
          0;
      stats['playlists'] = playlistCount;

      // Count classifications
      final classificationCount =
          Sqflite.firstIntValue(
            await _database!.rawQuery(
              'SELECT COUNT(*) FROM $_classificationsTable',
            ),
          ) ??
          0;
      stats['classifications'] = classificationCount;

      return stats;
    } catch (e) {
      Logger.error('Failed to get database stats: $e');
      return {};
    }
  }
}

/// Track with statistics
class AudioTrackWithStats {
  final AudioTrack track;
  final int playCount;
  final DateTime? lastPlayed;

  const AudioTrackWithStats({
    required this.track,
    required this.playCount,
    this.lastPlayed,
  });
}

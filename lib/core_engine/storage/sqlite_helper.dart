import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

@Deprecated('Use MudooDatabase in lib/core/database/database_service.dart instead')
/// SQLite database helper for Mudoo's local storage needs.
/// Manages database creation, migrations, and core CRUD operations.
class SQLiteHelper {
  static final SQLiteHelper _instance = SQLiteHelper._internal();
  static Database? _database;

  factory SQLiteHelper() => _instance;

  SQLiteHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'mudoo.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // User states table for State Intelligence Layer
    await db.execute('''
      CREATE TABLE user_states (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        state TEXT NOT NULL,
        confidence REAL NOT NULL,
        timestamp INTEGER NOT NULL
      )
    ''');

    // Listening history table
    await db.execute('''
      CREATE TABLE listening_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        song_id TEXT NOT NULL,
        song_title TEXT,
        artist TEXT,
        duration_seconds INTEGER,
        timestamp INTEGER NOT NULL
      )
    ''');

    // Playlists table
    await db.execute('''
      CREATE TABLE playlists (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    // Playlist songs junction table
    await db.execute('''
      CREATE TABLE playlist_songs (
        playlist_id INTEGER,
        song_id TEXT,
        position INTEGER,
        FOREIGN KEY (playlist_id) REFERENCES playlists (id)
      )
    ''');

    // Favorites table
    await db.execute('''
      CREATE TABLE favorites (
        song_id TEXT PRIMARY KEY,
        added_at INTEGER NOT NULL
      )
    ''');

    // Create all V2 feature tables on fresh install
    await _migrateV1toV2(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) await _migrateV1toV2(db);
  }

  /// V2 — Lyrics, Fingerprinting, Wrapped Analytics, Smart Playlists,
  ///       DJ Mode, Local Share, Session Transfer, Enrichment Queue
  Future<void> _migrateV1toV2(Database db) async {
    // Lyrics storage
    await db.execute('''
      CREATE TABLE IF NOT EXISTS lyrics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        song_id TEXT NOT NULL UNIQUE,
        content TEXT NOT NULL,
        format TEXT NOT NULL DEFAULT 'plain',
        is_synced INTEGER NOT NULL DEFAULT 0,
        source TEXT,
        created_at INTEGER NOT NULL,
        is_user_edited INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Synced lyric lines with timestamps
    await db.execute('''
      CREATE TABLE IF NOT EXISTS lyric_lines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        lyrics_id INTEGER NOT NULL,
        timestamp_ms INTEGER NOT NULL,
        text TEXT NOT NULL,
        FOREIGN KEY (lyrics_id) REFERENCES lyrics (id) ON DELETE CASCADE
      )
    ''');

    // Audio fingerprints (offline Shazam)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS audio_fingerprints (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        song_id TEXT,
        file_hash TEXT NOT NULL UNIQUE,
        fingerprint_data TEXT NOT NULL,
        recorded_at INTEGER NOT NULL,
        is_identified INTEGER NOT NULL DEFAULT 0,
        identified_title TEXT,
        identified_artist TEXT,
        identified_album TEXT
      )
    ''');

    // Recognition queue for deferred online lookup
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recognition_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fingerprint_id INTEGER NOT NULL,
        audio_clip_path TEXT,
        attempts INTEGER NOT NULL DEFAULT 0,
        last_attempt INTEGER,
        status TEXT NOT NULL DEFAULT 'pending',
        FOREIGN KEY (fingerprint_id) REFERENCES audio_fingerprints (id) ON DELETE CASCADE
      )
    ''');

    // Metadata enrichment queue
    await db.execute('''
      CREATE TABLE IF NOT EXISTS enrichment_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        song_id TEXT NOT NULL,
        fields_needed TEXT NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'pending',
        created_at INTEGER NOT NULL
      )
    ''');

    // Yearly wrapped analytics snapshots
    await db.execute('''
      CREATE TABLE IF NOT EXISTS wrapped_snapshots (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        year INTEGER NOT NULL UNIQUE,
        data_json TEXT NOT NULL,
        generated_at INTEGER NOT NULL
      )
    ''');

    // Smart playlist rules
    await db.execute('''
      CREATE TABLE IF NOT EXISTS smart_playlists (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        rule_type TEXT NOT NULL,
        params_json TEXT,
        is_auto_refresh INTEGER NOT NULL DEFAULT 1,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    // DJ mode sessions
    await db.execute('''
      CREATE TABLE IF NOT EXISTS dj_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        seed_track_id TEXT NOT NULL,
        queue_json TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // Local share packages (.mudoo)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS share_packages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        package_path TEXT NOT NULL,
        content_type TEXT NOT NULL,
        content_json TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        expires_at INTEGER
      )
    ''');

    // Full-text search for lyrics
    await db.execute('''
      CREATE VIRTUAL TABLE IF NOT EXISTS lyrics_fts USING fts4(
        song_id, content
      )
    ''');
  }

  /// Insert a record and return the ID
  Future<int> insert(String table, Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert(
      table,
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Query records
  Future<List<Map<String, dynamic>>> query(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    final db = await database;
    return await db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
    );
  }

  /// Update records
  Future<int> update(
    String table,
    Map<String, dynamic> data, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    return await db.update(table, data, where: where, whereArgs: whereArgs);
  }

  /// Delete records
  Future<int> delete(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    return await db.delete(table, where: where, whereArgs: whereArgs);
  }

  /// Execute raw SQL with optional [arguments] for parameterization.
  Future<void> execute(String sql, [List<dynamic>? arguments]) async {
    final db = await database;
    await db.execute(sql, arguments);
  }

  /// Close database
  /// Inject an already-open database for isolated repository tests.
  /// This does not alter the on-device database path or schema.
  void setDatabaseForTesting(Database? database) {
    _database = database;
  }

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}

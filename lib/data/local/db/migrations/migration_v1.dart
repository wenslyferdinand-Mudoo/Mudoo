// cspell:disable
import 'package:sqflite/sqflite.dart';

/// ============================================================
/// MIGRATION V1 — Initial schema definition
/// Called by MudooDatabase.onCreate when DB is first created.
/// Each future version adds a MigrationV2, V3, etc.
/// ============================================================
class MigrationV1 {
  static const int version = 1;

  /// All CREATE TABLE statements for version 1.
  static Future<void> apply(Database db) async {
    await db.transaction((txn) async {
      await txn.execute(_createTracks);
      await txn.execute(_createPlaylists);
      await txn.execute(_createPlaylistTracks);
      await txn.execute(_createListeningStats);
      await txn.execute(_createIndexes);
    });
  }

  // ── Schema definitions ────────────────────────────────────

  static const String _createTracks = '''
    CREATE TABLE IF NOT EXISTS tracks (
      id            TEXT    PRIMARY KEY,
      path          TEXT    NOT NULL,
      title         TEXT    NOT NULL DEFAULT 'Unknown',
      artist        TEXT    NOT NULL DEFAULT 'Unknown',
      album         TEXT    NOT NULL DEFAULT 'Unknown',
      duration_ms   INTEGER NOT NULL DEFAULT 0,
      genre         TEXT,
      album_art_path TEXT,
      year          INTEGER,
      track_number  INTEGER,
      last_modified INTEGER,
      file_size     INTEGER,
      created_at    INTEGER NOT NULL DEFAULT (strftime('%s','now') * 1000)
    )
  ''';

  static const String _createPlaylists = '''
    CREATE TABLE IF NOT EXISTS playlists (
      id          TEXT    PRIMARY KEY,
      name        TEXT    NOT NULL,
      description TEXT,
      cover_url   TEXT,
      is_system   INTEGER NOT NULL DEFAULT 0,
      created_at  INTEGER NOT NULL,
      updated_at  INTEGER NOT NULL
    )
  ''';

  static const String _createPlaylistTracks = '''
    CREATE TABLE IF NOT EXISTS playlist_tracks (
      playlist_id TEXT    NOT NULL,
      track_id    TEXT    NOT NULL,
      position    INTEGER NOT NULL DEFAULT 0,
      added_at    INTEGER NOT NULL DEFAULT (strftime('%s','now') * 1000),
      PRIMARY KEY (playlist_id, track_id)
    )
  ''';

  static const String _createListeningStats = '''
    CREATE TABLE IF NOT EXISTS listening_stats (
      track_id    TEXT    PRIMARY KEY,
      play_count  INTEGER NOT NULL DEFAULT 0,
      last_played INTEGER,
      is_favorite INTEGER NOT NULL DEFAULT 0
    )
  ''';

  static const String _createIndexes = '''
    CREATE INDEX IF NOT EXISTS idx_tracks_title ON tracks(title);
    CREATE INDEX IF NOT EXISTS idx_tracks_artist ON tracks(artist);
    CREATE INDEX IF NOT EXISTS idx_tracks_album ON tracks(album);
    CREATE INDEX IF NOT EXISTS idx_playlist_tracks_pid ON playlist_tracks(playlist_id)
  ''';
}

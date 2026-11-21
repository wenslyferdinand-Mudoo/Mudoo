-- Signature fixture mirrors the DAO-oriented MigrationV1 shape.
PRAGMA user_version = 1;
CREATE TABLE tracks (
  id TEXT PRIMARY KEY, path TEXT NOT NULL, title TEXT NOT NULL DEFAULT 'Unknown',
  artist TEXT NOT NULL DEFAULT 'Unknown', album TEXT NOT NULL DEFAULT 'Unknown',
  duration_ms INTEGER NOT NULL DEFAULT 0, genre TEXT, album_art_path TEXT,
  year INTEGER, track_number INTEGER, last_modified INTEGER,
  file_size INTEGER, created_at INTEGER NOT NULL
);
CREATE TABLE playlists (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, description TEXT,
  cover_url TEXT, is_system INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL
);

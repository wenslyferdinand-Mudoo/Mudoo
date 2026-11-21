-- Signature fixture only; not a production database or migration script.
PRAGMA user_version = 2;
CREATE TABLE tracks (
  id TEXT PRIMARY KEY, path TEXT NOT NULL, title TEXT NOT NULL,
  artist TEXT, album TEXT, duration_ms INTEGER NOT NULL DEFAULT 0,
  file_hash TEXT NOT NULL, date_added INTEGER NOT NULL,
  date_modified INTEGER NOT NULL, cover_art_path TEXT
);
CREATE TABLE playlists (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, description TEXT,
  type TEXT NOT NULL, date_created INTEGER NOT NULL,
  date_modified INTEGER NOT NULL
);

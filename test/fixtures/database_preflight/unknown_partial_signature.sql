-- Must remain unknown; a subset of canonical columns is not sufficient.
PRAGMA user_version = 2;
CREATE TABLE tracks (id TEXT PRIMARY KEY, path TEXT NOT NULL, title TEXT NOT NULL);
CREATE TABLE playlists (id TEXT PRIMARY KEY, name TEXT NOT NULL, type TEXT NOT NULL);

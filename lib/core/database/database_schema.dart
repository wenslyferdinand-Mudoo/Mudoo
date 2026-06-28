// ignore_for_file: constant_identifier_names

/// =====================================================
/// MUDOO DATABASE SCHEMA & MODELS
/// Offline-First Audio Player Database Architecture
/// =====================================================

library mudoo.database.schema;

/// Media Library Database Version
const int MEDIA_LIBRARY_DB_VERSION = 2;

/// =====================================================
/// TABLE: tracks - Complete media index
/// =====================================================
const String CREATE_TABLE_TRACKS = '''
CREATE TABLE IF NOT EXISTS tracks (
  id TEXT PRIMARY KEY,
  path TEXT UNIQUE NOT NULL,
  title TEXT NOT NULL,
  artist TEXT,
  album TEXT,
  album_artist TEXT,
  genre TEXT,
  year INTEGER,
  track_number INTEGER,
  disc_number INTEGER,
  duration_ms INTEGER,
  bitrate INTEGER,
  sample_rate INTEGER,
  file_size INTEGER,
  file_hash TEXT,
  format TEXT,
  cover_art_path TEXT,
  lyrics_path TEXT,
  play_count INTEGER DEFAULT 0,
  skip_count INTEGER DEFAULT 0,
  last_played INTEGER,
  date_added INTEGER NOT NULL,
  date_modified INTEGER NOT NULL,
  is_favorite INTEGER DEFAULT 0,
  rating INTEGER,
  mood TEXT,
  tempo REAL,
  energy REAL,
  is_audiobook INTEGER DEFAULT 0,
  is_podcast INTEGER DEFAULT 0,
  podcast_episode_number INTEGER,
  podcast_season_number INTEGER,
  last_metadata_sync INTEGER,
  fingerprint TEXT,
  is_identified INTEGER DEFAULT 0,
  unidentified_fingerprint_data TEXT,
  language TEXT,
  language_confidence REAL DEFAULT 0.0
);
''';

/// =====================================================
/// TABLE: albums - Album metadata
/// =====================================================
const String CREATE_TABLE_ALBUMS = '''
CREATE TABLE IF NOT EXISTS albums (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  artist TEXT,
  album_artist TEXT,
  year INTEGER,
  genre TEXT,
  track_count INTEGER DEFAULT 0,
  duration_ms INTEGER DEFAULT 0,
  cover_art_path TEXT,
  date_added INTEGER NOT NULL
);
''';

/// =====================================================
/// TABLE: artists - Artist metadata
/// =====================================================
const String CREATE_TABLE_ARTISTS = '''
CREATE TABLE IF NOT EXISTS artists (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  album_count INTEGER DEFAULT 0,
  track_count INTEGER DEFAULT 0,
  total_duration_ms INTEGER DEFAULT 0,
  genre TEXT,
  bio TEXT,
  cover_art_path TEXT,
  date_added INTEGER NOT NULL
);
''';

/// =====================================================
/// TABLE: genres - Genre statistics
/// =====================================================
const String CREATE_TABLE_GENRES = '''
CREATE TABLE IF NOT EXISTS genres (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  track_count INTEGER DEFAULT 0,
  total_duration_ms INTEGER DEFAULT 0,
  color INTEGER
);
''';

/// =====================================================
/// TABLE: playlists - Playlist definitions
/// =====================================================
const String CREATE_TABLE_PLAYLISTS = """
CREATE TABLE IF NOT EXISTS playlists (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  type TEXT NOT NULL CHECK(type IN ('manual', 'smart', 'favorites', 'recently_played', 'recently_added', 'most_played', 'discover')),
  sort_order TEXT,
  filter_criteria TEXT,
  track_count INTEGER DEFAULT 0,
  duration_ms INTEGER DEFAULT 0,
  cover_art_path TEXT,
  date_created INTEGER NOT NULL,
  date_modified INTEGER NOT NULL,
  is_collaborative INTEGER DEFAULT 0,
  share_token TEXT,
  share_qr_data TEXT
);
""";

/// =====================================================
/// TABLE: playlist_tracks - Playlist track associations
/// =====================================================
const String CREATE_TABLE_PLAYLIST_TRACKS = '''
CREATE TABLE IF NOT EXISTS playlist_tracks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  playlist_id TEXT NOT NULL,
  track_id TEXT NOT NULL,
  position INTEGER NOT NULL,
  date_added INTEGER NOT NULL,
  added_by TEXT,
  FOREIGN KEY (playlist_id) REFERENCES playlists(id) ON DELETE CASCADE,
  FOREIGN KEY (track_id) REFERENCES tracks(id) ON DELETE CASCADE,
  UNIQUE(playlist_id, track_id, position)
);
''';

/// =====================================================
/// TABLE: listening_history - Play history for analytics
/// =====================================================
const String CREATE_TABLE_LISTENING_HISTORY = '''
CREATE TABLE IF NOT EXISTS listening_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  track_id TEXT NOT NULL,
  played_at INTEGER NOT NULL,
  duration_listened_ms INTEGER NOT NULL,
  completion_percentage REAL,
  context TEXT,
  device_id TEXT,
  shuffle_enabled INTEGER DEFAULT 0,
  repeat_mode TEXT,
  FOREIGN KEY (track_id) REFERENCES tracks(id) ON DELETE CASCADE
);
''';

/// =====================================================
/// TABLE: listening_analytics - Aggregated stats
/// =====================================================
const String CREATE_TABLE_LISTENING_ANALYTICS = """
CREATE TABLE IF NOT EXISTS listening_analytics (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  period_type TEXT NOT NULL CHECK(period_type IN ('daily', 'weekly', 'monthly', 'yearly')),
  period_start INTEGER NOT NULL,
  period_end INTEGER NOT NULL,
  total_plays INTEGER DEFAULT 0,
  total_duration_ms INTEGER DEFAULT 0,
  unique_tracks INTEGER DEFAULT 0,
  unique_artists INTEGER DEFAULT 0,
  unique_genres INTEGER DEFAULT 0,
  top_genres TEXT,
  top_artists TEXT,
  top_tracks TEXT,
  listening_patterns TEXT,
  mood_distribution TEXT
);
""";

/// =====================================================
/// TABLE: lyrics - Synced and static lyrics
/// =====================================================
const String CREATE_TABLE_LYRICS = '''
CREATE TABLE IF NOT EXISTS lyrics (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  track_id TEXT NOT NULL UNIQUE,
  source TEXT,
  is_synced INTEGER DEFAULT 0,
  plain_text TEXT,
  synced_data TEXT,
  language TEXT,
  date_fetched INTEGER,
  last_modified INTEGER,
  is_user_edited INTEGER NOT NULL DEFAULT 0,
  format TEXT NOT NULL DEFAULT 'plain',
  FOREIGN KEY (track_id) REFERENCES tracks(id) ON DELETE CASCADE
);
''';

/// =====================================================
/// TABLE: lyric_lines - Synced lyric lines with timestamps
/// =====================================================
const String CREATE_TABLE_LYRIC_LINES = '''
CREATE TABLE IF NOT EXISTS lyric_lines (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  lyrics_id INTEGER NOT NULL,
  timestamp_ms INTEGER NOT NULL,
  text TEXT NOT NULL,
  FOREIGN KEY (lyrics_id) REFERENCES lyrics (id) ON DELETE CASCADE
);
''';

/// =====================================================
/// TABLE: metadata_cache - Online metadata cache
/// =====================================================
const String CREATE_TABLE_METADATA_CACHE = '''
CREATE TABLE IF NOT EXISTS metadata_cache (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  track_id TEXT NOT NULL,
  source TEXT,
  data_type TEXT NOT NULL,
  data TEXT NOT NULL,
  confidence REAL,
  date_fetched INTEGER NOT NULL,
  expiry_date INTEGER,
  is_user_edited INTEGER DEFAULT 0
);
''';

/// =====================================================
/// TABLE: audio_fingerprints - Fingerprint queue
/// =====================================================
const String CREATE_TABLE_AUDIO_FINGERPRINTS = '''
CREATE TABLE IF NOT EXISTS audio_fingerprints (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  recording_path TEXT,
  fingerprint_data TEXT NOT NULL,
  recorded_at INTEGER NOT NULL,
  is_processed INTEGER DEFAULT 0,
  result_track_id TEXT,
  result_confidence REAL,
  result_metadata TEXT,
  processed_at INTEGER,
  file_hash TEXT UNIQUE,
  is_identified INTEGER NOT NULL DEFAULT 0,
  identified_title TEXT,
  identified_artist TEXT,
  identified_album TEXT
);
''';

/// =====================================================
/// TABLE: recognition_queue - Recognition queue for deferred online lookup
/// =====================================================
const String CREATE_TABLE_RECOGNITION_QUEUE = '''
CREATE TABLE IF NOT EXISTS recognition_queue (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  fingerprint_id INTEGER NOT NULL,
  audio_clip_path TEXT,
  attempts INTEGER NOT NULL DEFAULT 0,
  last_attempt INTEGER,
  status TEXT NOT NULL DEFAULT 'pending',
  FOREIGN KEY (fingerprint_id) REFERENCES audio_fingerprints (id) ON DELETE CASCADE
);
''';

/// =====================================================
/// TABLE: enrichment_queue - Metadata enrichment queue
/// =====================================================
const String CREATE_TABLE_ENRICHMENT_QUEUE = '''
CREATE TABLE IF NOT EXISTS enrichment_queue (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  track_id TEXT NOT NULL,
  fields_needed TEXT NOT NULL,
  attempts INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'pending',
  created_at INTEGER NOT NULL
);
''';

/// =====================================================
/// TABLE: scan_jobs - Background scanning jobs
/// =====================================================
const String CREATE_TABLE_SCAN_JOBS = '''
CREATE TABLE IF NOT EXISTS scan_jobs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  job_type TEXT NOT NULL,
  status TEXT NOT NULL,
  started_at INTEGER,
  completed_at INTEGER,
  total_items INTEGER DEFAULT 0,
  processed_items INTEGER DEFAULT 0,
  error_count INTEGER DEFAULT 0,
  scan_paths TEXT,
  new_tracks_found INTEGER DEFAULT 0,
  updated_tracks INTEGER DEFAULT 0,
  removed_tracks INTEGER DEFAULT 0,
  errors TEXT
);
''';

/// =====================================================
/// TABLE: user_states - User states for AI/DJ features
/// =====================================================
const String CREATE_TABLE_USER_STATES = '''
CREATE TABLE IF NOT EXISTS user_states (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  state TEXT NOT NULL,
  confidence REAL NOT NULL,
  timestamp INTEGER NOT NULL
);
''';

/// =====================================================
/// TABLE: wrapped_snapshots - Yearly wrapped analytics snapshots
/// =====================================================
const String CREATE_TABLE_WRAPPED_SNAPSHOTS = '''
CREATE TABLE IF NOT EXISTS wrapped_snapshots (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  year INTEGER NOT NULL UNIQUE,
  data_json TEXT NOT NULL,
  generated_at INTEGER NOT NULL
);
''';

/// =====================================================
/// TABLE: smart_playlists - Smart playlist rules
/// =====================================================
const String CREATE_TABLE_SMART_PLAYLISTS = '''
CREATE TABLE IF NOT EXISTS smart_playlists (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  rule_type TEXT NOT NULL,
  params_json TEXT,
  is_auto_refresh INTEGER NOT NULL DEFAULT 1,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
''';

/// =====================================================
/// TABLE: dj_sessions - DJ mode sessions
/// =====================================================
const String CREATE_TABLE_DJ_SESSIONS = '''
CREATE TABLE IF NOT EXISTS dj_sessions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  seed_track_id TEXT NOT NULL,
  queue_json TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  is_active INTEGER NOT NULL DEFAULT 1
);
''';

/// =====================================================
/// TABLE: share_packages - Local share packages (.mudoo)
/// =====================================================
const String CREATE_TABLE_SHARE_PACKAGES = '''
CREATE TABLE IF NOT EXISTS share_packages (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  package_path TEXT NOT NULL,
  content_type TEXT NOT NULL,
  content_json TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  expires_at INTEGER
);
''';

/// =====================================================
/// TABLE: classifications - Music classification data
/// =====================================================
const String CREATE_TABLE_CLASSIFICATIONS = '''
CREATE TABLE IF NOT EXISTS classifications (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  track_id TEXT NOT NULL,
  genre TEXT NOT NULL,
  language TEXT NOT NULL,
  confidence REAL DEFAULT 0.0,
  source TEXT NOT NULL DEFAULT 'automatic',
  classified_at INTEGER NOT NULL,
  FOREIGN KEY (track_id) REFERENCES tracks (id) ON DELETE CASCADE
);
''';

/// =====================================================
/// TABLE: settings - App settings and preferences
/// =====================================================
const String CREATE_TABLE_SETTINGS = '''
CREATE TABLE IF NOT EXISTS settings (
  key TEXT PRIMARY KEY,
  value TEXT,
  value_type TEXT,
  date_modified INTEGER
);
''';

/// =====================================================
/// FULL-TEXT SEARCH INDEX for tracks
/// =====================================================
const String CREATE_FTS_INDEX_TRACKS = '''
CREATE VIRTUAL TABLE IF NOT EXISTS tracks_fts USING fts5(
  title,
  artist,
  album,
  genre,
  content=tracks,
  content_rowid=id
);
''';

/// =====================================================
/// FULL-TEXT SEARCH INDEX for lyrics
/// =====================================================
const String CREATE_FTS_INDEX_LYRICS = '''
CREATE VIRTUAL TABLE IF NOT EXISTS lyrics_fts USING fts4(
  song_id, content
);
''';

/// =====================================================
/// INDEXES for performance
/// =====================================================
const String CREATE_INDEXES = '''
CREATE INDEX IF NOT EXISTS idx_tracks_artist ON tracks(artist);
CREATE INDEX IF NOT EXISTS idx_tracks_album ON tracks(album);
CREATE INDEX IF NOT EXISTS idx_tracks_genre ON tracks(genre);
CREATE INDEX IF NOT EXISTS idx_tracks_date_added ON tracks(date_added);
CREATE INDEX IF NOT EXISTS idx_tracks_last_played ON tracks(last_played);
CREATE INDEX IF NOT EXISTS idx_tracks_play_count ON tracks(play_count);
CREATE INDEX IF NOT EXISTS idx_tracks_is_favorite ON tracks(is_favorite);
CREATE INDEX IF NOT EXISTS idx_tracks_file_hash ON tracks(file_hash);
CREATE INDEX IF NOT EXISTS idx_tracks_fingerprint ON tracks(fingerprint);
CREATE INDEX IF NOT EXISTS idx_playlist_tracks_playlist ON playlist_tracks(playlist_id);
CREATE INDEX IF NOT EXISTS idx_listening_history_track ON listening_history(track_id);
CREATE INDEX IF NOT EXISTS idx_listening_history_played_at ON listening_history(played_at);
CREATE INDEX IF NOT EXISTS idx_classifications_track ON classifications(track_id);
''';

/// All table creation statements
const List<String> ALL_CREATE_TABLES = [
  CREATE_TABLE_TRACKS,
  CREATE_TABLE_ALBUMS,
  CREATE_TABLE_ARTISTS,
  CREATE_TABLE_GENRES,
  CREATE_TABLE_PLAYLISTS,
  CREATE_TABLE_PLAYLIST_TRACKS,
  CREATE_TABLE_LISTENING_HISTORY,
  CREATE_TABLE_LISTENING_ANALYTICS,
  CREATE_TABLE_LYRICS,
  CREATE_TABLE_LYRIC_LINES,
  CREATE_TABLE_METADATA_CACHE,
  CREATE_TABLE_AUDIO_FINGERPRINTS,
  CREATE_TABLE_RECOGNITION_QUEUE,
  CREATE_TABLE_ENRICHMENT_QUEUE,
  CREATE_TABLE_SCAN_JOBS,
  CREATE_TABLE_USER_STATES,
  CREATE_TABLE_WRAPPED_SNAPSHOTS,
  CREATE_TABLE_SMART_PLAYLISTS,
  CREATE_TABLE_DJ_SESSIONS,
  CREATE_TABLE_SHARE_PACKAGES,
  CREATE_TABLE_CLASSIFICATIONS,
  CREATE_TABLE_SETTINGS,
  CREATE_FTS_INDEX_TRACKS,
  CREATE_FTS_INDEX_LYRICS,
  CREATE_INDEXES,
];

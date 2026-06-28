# Mudoo Database Architecture

## Overview
Mudoo uses a unified SQLite database as the single source of truth for all persistent data. This replaces the previous fragmented architecture that used multiple SQLite files and Hive boxes.

**Database File:** `mudoo_library.db`
**Current Version:** 2

## Key Components

### 1. MudooDatabase (`lib/core/database/database_service.dart`)
The central service managing the SQLite connection, schema initialization, and migrations. It includes a comprehensive migration layer that automatically transfers data from legacy sources (Hive boxes and old `mudoo.db`) upon first launch of the unified version.

### 2. Database Schema (`lib/core/database/database_schema.dart`)
Contains all table definitions and SQL creation statements.

### 3. Migration Logic
The database service handles migrations from:
- **Hive:** Favorites, history, preferences, and play counts.
- **Legacy SQLite (`mudoo.db`):** Tracks, playlists, classifications, and lyrics.

Once migration is successful, a flag `migration_completed` is set in the `settings` table to prevent redundant operations.

## Unified Tables

| Table | Description | Legacy Source |
|-------|-------------|---------------|
| `tracks` | Master index of all audio files and metadata. | SQLite (`mudoo.db`), Hive (`stats`) |
| `playlists` | User and smart playlist definitions. | SQLite (`mudoo.db`), JSON (SharedPrefs) |
| `playlist_tracks` | Many-to-many junction for tracks in playlists. | SQLite (`mudoo.db`) |
| `listening_history` | Individual play events for analytics. | Hive (`history`), SQLite (`mudoo.db`) |
| `lyrics` | Track lyrics (plain and synced). | SQLite (`mudoo.db`) |
| `lyric_lines` | Individual timestamped lines for synced lyrics. | SQLite (`mudoo.db`) |
| `classifications` | AI-generated genre and language data. | SQLite (`mudoo.db`) |
| `settings` | App-wide preferences and state. | Hive (`preferences`), SQLite (`mudoo.db`) |
| `audio_fingerprints` | Offline fingerprints for track identification. | SQLite (`mudoo.db`) |
| `recognition_queue` | Tasks for online track identification. | SQLite (`mudoo.db`) |
| `enrichment_queue` | Tasks for fetching missing metadata. | SQLite (`mudoo.db`) |
| `user_states` | AI/DJ state intelligence data. | SQLite (`mudoo.db`) |
| `wrapped_snapshots` | Cached yearly analytics summaries. | SQLite (`mudoo.db`) |
| `smart_playlists` | Rules for auto-refreshing playlists. | SQLite (`mudoo.db`) |
| `share_packages` | Metadata for local content sharing. | SQLite (`mudoo.db`) |

## Usage for Developers

Repositories and Services should use the generic CRUD methods in `MudooDatabase` or access the `database` getter for complex queries.

```dart
final db = MudooDatabase();
// Insert
await db.insert('settings', {'key': 'theme', 'value': 'dark'});
// Query
final rows = await db.query('tracks', where: 'is_favorite = ?', whereArgs: [1]);
```

## Legacy Files (Deleted)
- `lib/services/hive_database_service.dart`
- `lib/services/database_service.dart`
- `lib/core_engine/storage/sqlite_helper.dart`

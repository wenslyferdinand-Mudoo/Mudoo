# MUDOO — Persistence access inventory and ownership matrix

**Audit date:** 2026-12-07  
**Audit branch:** `audit/issue-13-persistence-access-matrix`  
**Audit base:** `c7311920807fdbf92b06f7120b2d099f17e6175c` (PR #124 head)  
**Code snapshot inspected for runtime services:** PR #127 head `c4a063d1b22ff207bcdc9b27ec67d85722c28870`  
**Status:** static inventory in progress; not an authorization to migrate or change runtime ownership.

## 1. Scope and evidence rules

This document records only source-level facts inspected in the cited code snapshot. It distinguishes confirmed persistence owners from readers/writers whose full cross-repository call graph has not yet been proven. GitHub code search did not return usable cross-reference results during this pass; absence from this report is not proof that a caller does not exist.

No production database, device data, Hive box, SharedPreferences value, Firebase configuration, or release artifact was accessed or changed.

## 2. Confirmed persistence stores and responsibilities

| Component | Store / location | Confirmed persisted domains | Confirmed operations | Target ownership |
|---|---|---|---|---|
| `MudooDatabase` | SQLite `mudoo_library.db` | Canonical tracks, playlists, listening history, favorites/settings according to its schema/API | CRUD, `recordPlayEvent`, `setFavorite`, `setSetting` | Sole owner of durable local domain data |
| Legacy `DatabaseService` | SQLite `mudoo.db`, schema version 1 | Tracks, classifications, playlists, playlist-track relations, aggregate listening stats, user preferences, search index | Track CRUD, classification CRUD, playlist operations, play-count increments, language updates, preferences | Temporary read-only compatibility/import source after migration |
| `PlayHistoryService` | SharedPreferences keys `mudoo_play_stats`, `mudoo_recent_tracks` | Per-track play count, last-played, favorite flag, recent track IDs (max 50) | Record play, set/toggle favorite, clear history, read cached stats | Compatibility facade; no independent durable writes after migration |
| `HiveDatabaseService` | Hive boxes `favorites`, `history`, `preferences`, `stats`, `cache` | Favorite IDs, event-like recent history entries, preferences, play counts, cache | Add/remove favorite, append/read/clear history, increment stats, preferences, cache | Durable boxes become read-only migration sources; cache remains a separate non-authoritative cache |
| `EqualizerService` | SharedPreferences keys `eq_enabled`, `eq_preset`, `eq_bands`, `eq_bass`, `eq_virt`, `eq_volume`, `eq_amp`, `eq_reverb` | Equalizer state, preset, five band gains, bass boost, virtualizer, volume, amplifier, reverb | `load`, `save`, `setEnabled` | Move durable settings to canonical SQLite; preserve typed values |
| `MediaLibraryService` | In-memory/cache and scanner-derived data (full storage contract not established here) | Library view / scan results | Initialize and expose library data | Rebuildable projection/cache; canonical track records remain SQLite-owned |
| `MusicScannerService` | Device media/filesystem | Audio files and extracted metadata | Discover and inspect audio files | External source of media; not a second domain database |

## 3. Domain → current sources → readers/writers → canonical destination

| Domain | Current sources confirmed | Confirmed readers | Confirmed writers | Canonical destination / migration rule |
|---|---|---|---|---|
| Track metadata | `mudoo_library.db`, `mudoo.db`; scanner is upstream source | MudooDatabase DAO; legacy DAO; MediaLibraryService consumers | Both SQLite services expose track writes | `MudooDatabase.tracks`; preserve IDs/path/metadata; do not invent missing `file_hash` values |
| Favorites | canonical SQLite, PlayHistory SharedPreferences cache, Hive `favorites`, legacy listening_stats.favorite | PlayHistory getters; Hive getters; SQLite consumers | PersistenceEngine currently calls PlayHistory and MudooDatabase; Hive exposes add/remove; legacy DAO stores favorite in stats | One canonical favorite field/record; reconcile conflicting values explicitly with provenance |
| Listening history | canonical `listening_history`, PlayHistory SharedPreferences, Hive `history`, legacy `listening_stats` aggregates | PlayHistory getters; Hive recent-history getter; ProfileScreen uses PlayHistoryService (previous source inspection) | PersistenceEngine currently writes PlayHistory and MudooDatabase for play events; Hive addToHistory; legacy incrementPlayCount | Preserve detailed events and aggregate counters separately; never synthesize historical event rows from aggregates |
| Play counts / last played | canonical track/history state, SharedPreferences stats, Hive `stats`, legacy `listening_stats` | PlayHistoryService and legacy stats DAO | PersistenceEngine, Hive increment, legacy increment | Canonical transactional aggregate derived/updated with canonical history event |
| Playlists | both SQLite files; legacy includes `playlist_tracks` | SQLite playlist APIs; full consumer graph pending | Both SQLite service APIs | Canonical playlists + ordered membership; preserve IDs, positions, timestamps, unknown references for reconciliation |
| Classifications / language | legacy `classifications`, legacy track language columns; canonical track metadata has language-related fields | Legacy classification/language APIs | Legacy `saveClassification`, `updateTrackLanguage` | Preserve genre/language/confidence/source/classified_at; schema mapping required before migration |
| General preferences | legacy `user_preferences`, Hive `preferences`, canonical `settings` | Legacy and Hive getters; canonical settings APIs | Legacy/Hive setters; canonical settings APIs | Canonical typed/serialized settings with explicit key mapping |
| User profile | canonical `settings` (PR #127 profile service) | UserProfileService / profile UI | UserProfileService writes JSON under dedicated keys | Already targets canonical settings; verify all call sites and error behavior |
| Equalizer | SharedPreferences | EqualizerService.load and UI state | EqualizerService.save/setEnabled; PersistenceEngine flush | Canonical settings rows; migration of eight keys; preserve defaults and ranges |
| Search index | legacy `search_index`; canonical FTS tables/triggers | Search APIs in both DB services | Legacy DAO updates legacy index; canonical DB schema manages FTS | Rebuildable index only after validating search coverage and FTS availability |
| Cache | Hive `cache`, in-memory service caches | Hive cache getters / services | Hive cache setters and cleanup | Not a source of truth; keep isolated and reconstructible |

## 4. Confirmed double-write and error-propagation defects

### 4.1 Playback events

At inspected PR #127 head `c4a063d1`, `PersistenceEngine._handleEvent` handles `songPlayed` and `playTrack` by awaiting both:

1. `PlayHistoryService().recordPlayById(trackId)`
2. `MudooDatabase().recordPlayEvent(...)`

This is two independent durable writes for one business event. The PR #127 description says events route to MudooDatabase, but the inspected source still calls both stores; implementation must take precedence over the PR description.

### 4.2 Favorite events

The same event handler calls both `PlayHistoryService.setFavorite` and `MudooDatabase.setFavorite` for add/remove events. This creates two independent favorite representations.

### 4.3 Errors may be hidden

- `PlayHistoryService._persist` catches and logs SharedPreferences errors without rethrowing.
- Its mutation methods also catch errors, so the caller may continue to the second write without knowing the first failed.
- Legacy `DatabaseService` DAO methods commonly catch and log errors, returning empty/null/default values or simply returning.
- `PersistenceEngine` catches handler errors and logs them; its event stream is not an acknowledgement channel to the originating UI.

A canonical persistence contract must propagate failures to the operation boundary, and the UI/event producer must not report durable success before commit.

## 5. Initialization and lifecycle findings

`InitializationManager.initialize()` currently initializes, in sequence:
- `PlayHistoryService`
- `HiveDatabaseService`
- legacy `DatabaseService`
- `MediaLibraryService`
- `EqualizerService.load()`

The inspected method does not initialize `MudooDatabase` as the explicit canonical owner. This must be changed only together with a defined readiness contract and migration compatibility path; otherwise screens may access SQLite before it is ready.

`PersistenceEngine._flushAll()` and `flush()` call `EqualizerService.save()`, so lifecycle flush currently persists EQ to SharedPreferences. EQ state is therefore another independent durable settings path.

## 6. Schema incompatibilities and migration constraints

- Legacy tracks do not have the canonical `file_hash` field, while the canonical tracks schema requires it. Do not insert a fabricated hash or silently discard records.
- Legacy playlists and canonical playlists use different field names and semantics; map type, timestamps, descriptions, system flags, IDs, membership and ordering explicitly.
- Legacy `listening_stats` stores aggregates. It is not equivalent to a detailed event log.
- Legacy classifications have no confirmed one-to-one table mapping in the canonical schema inspected so far.
- Legacy `user_preferences` and Hive preferences require typed/key-level reconciliation with canonical `settings`.
- Canonical FTS tables/triggers and legacy `search_index` differ. Search index can only be rebuilt after verifying the canonical index covers every required search behavior.
- The legacy service exposes a destructive `resetDatabase()` path that deletes `mudoo.db`. It must never be called as automatic recovery and must be inaccessible to runtime compatibility paths.

## 7. Unresolved inventory items — blocking code changes

1. Locate and inspect the exact `SQLiteHelper` implementation and determine whether it opens another SQLite file or is only a helper around an existing connection.
2. Identify the exact media-index database path/schema, if one exists, and all its readers/writers.
3. Complete repository-wide references for all five named services and their methods: UI screens, providers/notifiers, isolates, background jobs, widgets and tests.
4. Inspect all Hive call sites, including direct `Hive.box(...)` access that bypasses HiveDatabaseService.
5. Inspect all direct SharedPreferences call sites for history, favorites, profile, EQ and general preferences.
6. Establish canonical schema table-by-table, including indexes, triggers, foreign keys, constraints, `user_version`, FTS definitions and migration history.
7. Determine conflict policy for favorites/preferences and duplicate or missing playlist membership without using timestamps as an unsupported universal winner.
8. Establish the exact product definition of a play event (start, threshold, completion, replay) before changing event counting semantics.

Until these items are closed, the call graph is not exhaustive and no runtime write path should be removed.

## 8. Implementation sequence after inventory closure

1. Add canonical repository/API methods for every durable domain, including typed settings and equalizer state.
2. Add compatibility facades whose reads and writes delegate to the canonical repository; during the migration window, old stores are only read by an explicit importer/diagnostic.
3. Update initialization to await canonical DB readiness before dependent services.
4. Change the event handler to perform one canonical transaction per business event. For a play event, event insert and aggregate updates belong in one SQLite transaction.
5. Remove old writes only after every consumer has moved to canonical reads/writes.
6. Build idempotent import and reconciliation on isolated copies/fixtures, with source snapshots, import ledger, conflict report and rollback.
7. Validate counts and domain invariants, `PRAGMA integrity_check`, `PRAGMA foreign_key_check`, interruption/retry, restore, process death and cold restart.
8. Keep source databases/boxes/preferences intact and read-only through the observation period. Their deletion/retirement requires a separate decision and explicit authorization.

## 9. Non-goals and safety boundary

This inventory commit does not:
- modify `main`;
- change runtime database routing;
- open or migrate a user's real database;
- change database filenames or schema versions;
- delete, reset, truncate or clear any SQLite/Hive/SharedPreferences data;
- deploy Firebase rules or release an APK;
- merge PR #124 or PR #127.

**Exit criterion:** this inventory is complete only when every durable read/write call site has a source reference and owner, every schema has a full fingerprint, and the conflict/reconciliation rules are reviewed. Until then, status remains **IN PROGRESS**.


---

## 10. Second-pass findings — additional SQLite stores and concrete consumers

The repository tree was inspected at PR #127 head `c4a063d1b22ff207bcdc9b27ec67d85722c28870`. The following components were then fetched and read directly.

### 10.1 Three distinct SQLite file locations are present

| Component | Path construction | Filename | Schema/version | Confirmed role |
|---|---|---|---|---|
| `MudooDatabase` | `getApplicationDocumentsDirectory()` + filename | `mudoo_library.db` | `MEDIA_LIBRARY_DB_VERSION` | Current canonical candidate |
| Legacy `DatabaseService` | `getApplicationDocumentsDirectory()` + filename | `mudoo.db` | version 1 | Legacy track/playlists/settings store |
| `SQLiteHelper` | `getDatabasesPath()` + filename | `mudoo.db` | version 2 | Separate legacy feature store |
| `MediaIndex` | `getDatabasesPath()` + filename | `mudoo_media_index.db` | version 1 | Media metadata/search/hash/duplicate index |

**Important:** `DatabaseService` and `SQLiteHelper` use the same filename but different path providers. Their resolved physical paths must be measured on supported Android devices before any assumption that they are the same file. The current evidence indicates separate path namespaces; the actual resolved paths have not been measured on-device.

### 10.2 SQLiteHelper schema and confirmed consumers

`SQLiteHelper` creates or upgrades these tables:

- `user_states`
- `listening_history` with `song_id`, `song_title`, `artist`, `duration_seconds`, `timestamp`
- `playlists` and `playlist_songs`
- `favorites`
- `lyrics` and `lyric_lines`
- `audio_fingerprints` and `recognition_queue`
- `enrichment_queue`
- `wrapped_snapshots`
- `smart_playlists`
- `dj_sessions`
- `share_packages`
- `lyrics_fts`

Confirmed repositories/engines directly constructed with `SQLiteHelper`:

| Consumer | Reads | Writes | Migration concern |
|---|---|---|---|
| `FingerprintRepository` | fingerprint by file hash, unidentified fingerprints, pending recognition queue | save fingerprint, mark identified, enqueue/update/clear queue | Fingerprint table semantics and queue status must be preserved |
| `LyricsRepository` | lyrics by song, lyric lines, FTS search | save lyrics, replace lines, update FTS, delete lyrics | User-edited lyrics protection and line timestamps must be retained |
| `WrappedAnalyticsEngine` | listening history by `timestamp`, cached wrapped snapshots | persist generated yearly snapshots | Its history schema is not equivalent to canonical `listening_history` columns |

The `SQLiteHelper` class is marked deprecated but is still directly instantiated by these consumers. Deprecation annotations do not make its runtime use disappear.

### 10.3 MediaIndex data and consumer

`MediaIndex` owns the `mudoo_media_index.db` file and stores:
- `media_tracks`: metadata, file path, size, modification time, media type, file/content hashes, fingerprint and metadata completeness flags;
- `media_tracks_fts`: full-text index;
- `media_hashes`: file-hash-to-track/path mapping;
- `duplicate_groups` and `duplicate_group_tracks`: duplicate review state.

Confirmed consumer: `DuplicateDetectionService` uses `MediaIndex.instance` to load indexed tracks, persist duplicate groups and retrieve group members. The service is not merely a disposable text-search cache: duplicate-group review state and hash/path relations are durable data. Migration must preserve or explicitly rebuild these records from source media, without discarding user-reviewed grouping decisions.

The class is marked deprecated but remains used by `DuplicateDetectionService`. No complete proof of all `MediaIndex` references is available yet.

### 10.4 Media scanner and media-library distinction

- `MediaScannerService` directly writes batches of extracted track metadata into `MudooDatabase`'s `tracks` table. It uses a batch commit, and has deletion logic for tracks no longer found during a non-incremental scan. That deletion behavior needs separate review against playlists/history/favorites and foreign-key policy before it can be treated as safe.
- `MediaLibraryService` is a separate in-memory facade over `MusicScannerService`; its `_cachedTracks` list is a transient projection. It does not itself persist the scanned list in the inspected implementation.
- Therefore the two scanner classes must not be conflated: one is an in-memory scan facade, while the other writes the canonical candidate SQLite store.

### 10.5 SharedPreferences persistence is broader than history and EQ

Additional confirmed services:

| Component | Keys / data | Operations | Consolidation decision |
|---|---|---|---|
| `UserSettingsService` | `setting_theme`, `setting_language`, crossfade, normalization, auto-stop, speed, sleep timer, skip silence, lyrics display, notification controls, cover quality, cache limit, compact mode, widget enabled, haptic feedback, plus generic keys | Loads and immediately saves each setter | Candidate for canonical settings, but preserve key types/defaults and identify all consumers before redirect |
| `WidgetSettingsService` | `mudoo_widget_enabled_<id>` for three widget IDs | Read, set, load-all | Move to canonical settings only if native widget/background readers can access the same storage contract |
| `PrefsManager` | Generic SharedPreferences wrapper; last session, theme, language, playback volume, shuffle, repeat | Generic get/set/remove/clear | Must inventory every caller; generic `clear()` is destructive and cannot be used during migration |
| `WorkManagerService` background callback | `stats_total_playtime_minutes`, `stats_tracks_played`, `stats_favorite_genre`, `last_daily_report`, keys prefixed `cache_` | Reads stats and writes daily report timestamp | Background isolate data contract must be addressed; these keys are not proven to be authoritative or synchronized with canonical SQLite |
| `PlayHistoryService` | `mudoo_play_stats`, `mudoo_recent_tracks` | Serialized track stats and recent IDs | Compatibility/import source until read consumers move |
| `EqualizerService` | eight `eq_*` keys | Load/save | Canonical settings migration candidate |

The previous matrix's description of Hive as five boxes is confirmed by direct source inspection: `favorites`, `history`, `preferences`, `stats`, `cache`. The first four contain durable user/domain data; `cache` is rebuildable. `HiveDatabaseService.clearAll()` clears every box including the cache and must not be invoked as a migration or repair shortcut.

### 10.6 Playlist persistence has multiple implementations

- `PlaylistRepository` writes canonical `MudooDatabase` tables `playlists` and `playlist_tracks`.
- `PlaylistService` delegates to that repository.
- `PlaylistDao` also targets `MudooDatabase`, but serializes `cover_url`, `is_system`, `created_at`, `updated_at`, while the canonical playlist model/schema inspected elsewhere uses `type`, `date_created`, `date_modified` and related fields. Its CRUD methods catch errors and return without surfacing failure.
- `PlaylistRepository` has operations that mutate membership and then update aggregate fields in a separate database call rather than one transaction; create-with-tracks also inserts playlist then each membership separately. A crash can leave partial business operations.
- `clearTracks` does not call the aggregate-stat update helper in the inspected implementation.

The canonical playlist write contract should be centralized in one DAO/repository and all multi-row operations should be transactional.

## 11. Revised blocking issues

1. The storage inventory now includes at least **four SQLite openers/files**, counting both distinct `mudoo.db` path namespaces, plus Hive and SharedPreferences. The exact device-resolved file paths remain unverified.
2. `SQLiteHelper` stores feature data not represented as equivalent canonical tables/columns in the current inventory. It is not safe to redirect or retire it until lyrics, fingerprints/recognition, user states, wrapped snapshots, smart playlists, DJ sessions, local-share packages and enrichment queue have explicit destination decisions.
3. `MediaIndex` includes user-facing duplicate-group state as well as rebuildable indexes. These must be separated in migration design.
4. The `WrappedAnalyticsEngine` history schema (`song_id/timestamp/duration_seconds`) differs from canonical history (`track_id/played_at/duration_listened_ms`). A blind table rename/copy is unsafe.
5. `UserSettingsService`, `WidgetSettingsService`, `PrefsManager` and WorkManager background callbacks introduce more SharedPreferences keys and consumers than the first-pass matrix recorded.
6. The current `InitializationManager` does not explicitly initialize `SQLiteHelper` or `MediaIndex`; consumers can open them lazily. Their readiness, close and background-isolate lifecycle must be documented.
7. The full reference graph is still not exhaustive: GitHub code search returned no matches in this repository context, so the absence of additional callers cannot be inferred. Direct imports and call sites in remaining source files and platform/background entry points still require enumeration.

## 12. Revised implementation boundary

No service redirection or duplicate-write removal should begin until the project owner approves the target ownership of these additional feature domains. In particular, do not drop `SQLiteHelper` or `MediaIndex` merely because their classes carry `@Deprecated`: they still have live consumers and durable data.

The next safe task is a domain-level schema mapping for the newly discovered tables and settings keys, followed by a complete call-site map. Runtime code changes remain blocked pending that evidence.


## 13. Canonical schema crosswalk — SQLiteHelper feature tables

The canonical schema was inspected directly at PR #127 head. It is version 2 and currently declares: `tracks`, `albums`, `artists`, `genres`, `playlists`, `playlist_tracks`, `listening_history`, `listening_analytics`, `lyrics`, `metadata_cache`, `audio_fingerprints`, `scan_jobs`, `settings`, plus FTS virtual tables and triggers.

The following crosswalk is based on table definitions, not a claim that data has been migrated:

| SQLiteHelper table | Closest canonical structure | Compatibility assessment |
|---|---|---|
| `user_states` | None identified | No canonical destination; product/domain decision required |
| `listening_history(song_id, song_title, artist, duration_seconds, timestamp)` | `listening_history(track_id, played_at, duration_listened_ms, ...)` | Transform required; title/artist snapshots and any orphan song IDs need explicit retention policy |
| `playlists` + `playlist_songs(playlist_id, song_id, position)` | `playlists` + `playlist_tracks(playlist_id, track_id, position, date_added, ...)` | Mapping required; source playlist IDs are integer while canonical IDs are text; missing timestamp/date_added and FK behavior need explicit handling |
| `favorites(song_id, added_at)` | `tracks.is_favorite` | Reconcile by track ID; retain added_at only if product requires it because canonical tracks has no favorite timestamp |
| `lyrics(song_id, content, format, is_synced, source, created_at, is_user_edited)` + `lyric_lines` | `lyrics(track_id, source, is_synced, plain_text, synced_data, language, date_fetched, last_modified)` | Transform required; canonical schema has no separate lyric_lines table and does not declare `format` or `is_user_edited`; do not discard user-edit metadata |
| `audio_fingerprints(song_id, file_hash, fingerprint_data, recorded_at, is_identified, identified_title/artist/album)` | `audio_fingerprints(recording_path, fingerprint_data, recorded_at, is_processed, result_track_id, result_confidence, result_metadata, processed_at)` plus track fingerprint columns | Not field-compatible; identity/result semantics and file hash need a documented mapping |
| `recognition_queue` | None identified | Add canonical table or retain a separately owned queue; no silent drop |
| `enrichment_queue` | Partial relation to `metadata_cache` / `scan_jobs` | Not equivalent; queue status/attempts/fields-needed need an explicit destination |
| `wrapped_snapshots` | None identified | Could be rebuildable derived output, but retention/caching behavior must be decided |
| `smart_playlists` | `playlists.type/filter_criteria/sort_order` | Potential mapping; current canonical columns do not exactly represent all source rule fields and refresh semantics |
| `dj_sessions` | None identified | Requires a destination or explicit decision to treat as ephemeral; preserve active session/queue if durable |
| `share_packages` | `playlists.share_token/share_qr_data` only partially overlaps | Not equivalent; package path, content type/payload and expiry need a destination |
| `lyrics_fts` | canonical `lyrics_fts` | Rebuildable index, but tokenization and content mapping must be verified |

### 13.1 Canonical schema risk identified

The canonical `tracks.file_hash` is declared `TEXT NOT NULL`, while some older track records do not have a corresponding hash. The media scanner calculates a hash for new/updated records, but a legacy import cannot assume every historical row can be assigned a trustworthy value. The import contract must define whether to recompute hashes from accessible files, preserve unresolved records with a nullable staging representation, or block those records for manual reconciliation. Fabricated hashes are prohibited.

### 13.2 Additional API/transaction issues

- `PlaylistDao` uses old field names against canonical playlist storage and catches errors; it must not remain a parallel writer.
- The canonical playlist repository/service has multi-step create/add/remove/reorder operations. Operations that update both playlist rows and membership rows should use one transaction.
- `MediaScannerService` removes tracks not found in a full scan. Before relying on this behavior, verify FK cascades and the product policy for preserving history/favorites/playlists when a source audio file is temporarily inaccessible.
- The canonical database schema enables foreign keys in `onConfigure`, but the schema crosswalk still needs a real-device/integration proof that every connection path and migration maintains the expected PRAGMA state.

## 14. Recommended architecture decision for review

Do not force every feature table into `MudooDatabase` without a product-level ownership decision. The safe target is one authoritative local persistence boundary, which may internally own multiple SQLite tables/files only if the data ownership, transaction boundaries, backup contract and lifecycle are explicit. If the requirement is literally one physical SQLite file, all feature tables listed above need a reviewed canonical schema extension and migration plan before any legacy opener is retired.

The next implementation gate is therefore not merely a code refactor: it is approval of the canonical data model for feature domains that currently have no equivalent table, followed by an importer that can preserve all user-owned fields.

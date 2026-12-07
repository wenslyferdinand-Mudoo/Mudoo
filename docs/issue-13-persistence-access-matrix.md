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


## 15. Detailed migration gate — feature SQLite and durable local stores

This section extends the static inventory using the exact PR #127 source snapshot
`c4a063d1b22ff207bcdc9b27ec67d85722c28870`. It is a mapping proposal, not a migration
implementation or authorization.

### 15.1 SQLiteHelper feature database

Source opener: `lib/core_engine/storage/sqlite_helper.dart`
(blob `8032cac5cc49a122cd2ff5c85e6eed429a577eff`), database name
`mudoo.db` under `getDatabasesPath()`, schema version 2.

| Source table | Confirmed consumer / semantics | Proposed canonical treatment | Blocking condition |
|---|---|---|---|
| `user_states(id,state,confidence,timestamp)` | No repository consumer established in this pass | Preserve as a dedicated local intelligence-state domain, or formally classify as disposable only after product-owner decision | No canonical destination or retention decision |
| `listening_history(song_id,song_title,artist,duration_seconds,timestamp)` | `WrappedAnalyticsEngine` computes yearly listening analytics from these event rows | Map to canonical event history while preserving title/artist snapshots, source ID, exact timestamp and duration units | Canonical history currently links to track IDs; orphaned IDs and snapshot fields need a lossless strategy |
| `playlists` + `playlist_songs(playlist_id,song_id,position)` | Feature playlist data; full consumer graph not established | Canonical playlists and ordered membership, with stable ID mapping | Integer playlist IDs, missing membership uniqueness/FK rules and missing per-membership timestamps need explicit handling |
| `favorites(song_id,added_at)` | Favorite membership and original add timestamp | Canonical favorite state plus retained timestamp if product semantics require it | Canonical `tracks.is_favorite` does not retain `added_at`; IDs may not resolve to canonical tracks |
| `lyrics` + `lyric_lines` | `LyricsRepository` and lyric model; protects user-edited lyrics from automatic overwrite | Canonical lyrics plus a reviewed line representation or lossless serialized timed lines | Must retain `format`, `source`, `is_user_edited`, raw content, timestamps and every line timestamp/text; canonical schema currently lacks exact equivalents |
| `audio_fingerprints` | `FingerprintRepository` looks up by file hash and stores recognition result metadata | Canonical fingerprint domain with explicit mapping of hash, fingerprint payload, identified state and result metadata | Source file hash is generated by a custom sampled FNV-1a routine despite a SHA-256 comment in the model; do not reinterpret it as SHA-256 or merge with another hash namespace |
| `recognition_queue` | `FingerprintRepository` reads pending work, updates attempts/status and removes completed entries | Dedicated durable queue table or a reviewed queue subsystem | No equivalent canonical queue; attempts, last-attempt, status and audio clip path must survive |
| `enrichment_queue` | Table is created here; all consumers were not established in this pass | Preserve as a distinct queue until its consumers and retry contract are fully inventoried | Not equivalent to generic metadata cache or scan jobs |
| `wrapped_snapshots` | `WrappedAnalyticsEngine` caches yearly JSON snapshots and reloads them | Rebuildable cache only if the source event history is complete and calculations are deterministic; otherwise retain as user-visible historical output | Current history calculation uses source snapshot title/artist/time/duration; rebuild equivalence has not been proven |
| `smart_playlists` | Table stores rule type, JSON params, auto-refresh and timestamps | Map only after rule semantics are compared with canonical playlist filters and refresh behavior | Canonical playlist fields may not represent all source rules |
| `dj_sessions` | Stores seed track, queue JSON, created time and active flag | Preserve active and recoverable sessions unless explicitly declared ephemeral | No canonical destination; session restoration semantics not verified |
| `share_packages` | Stores package path, content type/payload and optional expiry | Preserve package metadata and expiry, or define an explicit export/cache lifecycle | Playlist share token fields are not equivalent to a local package payload/path |
| `lyrics_fts` (FTS4) | Used by `LyricsRepository.searchLyrics` | Rebuild from canonical lyric content after validating equivalent tokenization/search behavior | Canonical FTS implementation differs; search parity and FTS engine availability need tests |

**Additional source-level risks:**

- `SQLiteHelper.insert()` uses `ConflictAlgorithm.replace` generically. SQLite REPLACE can
  delete and recreate a conflicting row; it must not be treated as a neutral UPSERT for
  entities with dependent rows or stable row identity.
- `LyricsRepository.save()` writes the lyric row, timed lines and FTS row through separate
  operations rather than one explicit transaction. An interruption can leave partial lyric
  state. The future canonical repository must commit all related rows/index maintenance
  atomically and preserve the user-edit overwrite guard.
- `WrappedAnalyticsEngine` reads `song_title`, `artist`, `duration_seconds` and
  `timestamp` from the feature history table. A migration that copies only track IDs into
  canonical history would change analytics and could lose historical snapshots.
- `FingerprintEngine.computeFileHash()` samples file bytes at 64-byte intervals and uses
  32-bit FNV-1a; its source comment calls it SHA-256, which is inaccurate. Existing values
  must remain in a separately identified legacy hash namespace unless a versioned
  recomputation from the actual file is performed and validated.

### 15.2 MediaIndex database

Source opener: `lib/features/media_library/services/media_index.dart`
(blob `ad2141db26280c537898456c4ae83bec63af25e4`), database
`mudoo_media_index.db` under `getDatabasesPath()`, schema version 1.

| Source table | Confirmed semantics | Proposed canonical treatment | Blocking condition |
|---|---|---|---|
| `media_tracks` | Indexed file metadata, file identity, media type/status, hashes, fingerprint and completeness flags | Reconcile as a library-index projection of canonical tracks; do not automatically promote every index row to a playable track | Must distinguish discovered file, canonical track and stale/unavailable file; file hash required |
| `media_tracks_fts` | FTS4 projection of title/artist/album/genre/composer | Rebuildable index from the chosen canonical searchable fields | Search parity and tokenizer behavior not tested |
| `media_hashes` | File hash → track ID/path lookup | Rebuildable lookup index only after hash algorithm/version and duplicate semantics are fixed | Current hash namespace must not be conflated with the fingerprint hash above |
| `duplicate_groups` + `duplicate_group_tracks` | Persisted duplicate groups and their member track IDs/reason | Preserve as reviewable derived state until it is proven safe to recompute | User-visible review/decisions and stale-group behavior have not been assessed |

**Additional source-level risks:**

- `MediaIndex.indexTrack()` performs the main row, FTS row and hash row writes as separate
  operations; unlike `indexBatch()`, it does not wrap the three changes in a transaction.
- `saveDuplicateGroups()` replaces all stored groups in one transaction. This is atomic,
  but it is a full refresh and can erase any future per-group review state unless that state
  is explicitly preserved.
- `getFavorites()` does not query a favorite flag or favorites relation: it selects tracks
  whose `play_count` is above the average of tracks with plays. This is a behavioral
  mismatch, not a valid favorite migration rule.
- `getRecentlyPlayed()` orders by `last_modified` as a proxy, not by a confirmed play
  timestamp. Do not migrate this ordering as authoritative listening chronology.
- `removeTrack()` deletes index records and related projections; it must not be reused as
  a canonical library deletion operation.

### 15.3 Cross-store migration rules

1. Treat the four SQLite opener/path combinations as separate source identities until
   Android path resolution and file identity have been verified on a controlled test device.
2. Treat Hive `favorites`, `history`, `preferences` and `stats` as durable sources;
   `cache` alone is rebuildable. Never call `HiveDatabaseService.clearAll()` during
   migration because it clears durable boxes as well as cache.
3. Treat SharedPreferences keys as typed data. Preserve key, value type, default semantics
   and version; do not migrate a stringified representation without a reversible parser.
4. For conflicting favorites/history/counts, do not choose a winner by last-write-wins
   without reliable timestamps and provenance. Produce a reconciliation report and
   deterministic policy before import.
5. Preserve unknown/orphaned references in a staging/reconciliation area. Do not drop them,
   fabricate track IDs or hashes, or force invalid foreign keys into canonical tables.
6. A migration ledger must record source identity, source schema fingerprint, source row
   identity, destination identity, transform version, import outcome and error. A repeated
   run must be idempotent and independently auditable.
7. Validate row counts by domain and content digests, not just total counts. For timed lyrics,
   playlist ordering, history events, queue state and user edits, compare field-level
   invariants.
8. Keep all legacy sources read-only during the verification phase. A compatibility facade
   must not dual-write.

### 15.4 Required decisions before runtime changes

- Approve whether the target is one physical SQLite file or one authoritative persistence
  boundary that may own multiple physical stores. These are different architectural goals.
- Approve retention/ownership for user states, recognition/enrichment queues, DJ sessions,
  share packages, classification provenance, duplicate review state and favorite timestamps.
- Approve stable ID and orphan policy for legacy playlist/history/lyrics/fingerprint records.
- Approve a versioned hash policy distinguishing SHA-256, legacy FNV-1a and content hashes.
- Approve the canonical lyrics representation, including format, source, user edits and timed
  line precision.
- Complete repository-wide consumer discovery for every table and SharedPreferences/Hive key.

**Exit status:** inventory expanded; runtime migration remains blocked. No application code,
database schema, database file, user data, branch protection, deployment, release or `main`
was modified by this documentation update.


## 16. Confirmed consumer graph — expanded source pass

**Snapshot:** PR #127 head `c4a063d1b22ff207bcdc9b27ec67d85722c28870`.
The Git tree contained 326 Dart files. This pass inspected the 53 persistence-/feature-related
paths selected by filename and symbol relevance. This is a targeted source pass, not yet a
complete compiler-backed call graph of all 326 files.

### 16.1 Active consumers of deprecated SQLiteHelper

| Persistence entry point | Confirmed consumer chain | Durable data touched |
|---|---|---|
| `SQLiteHelper` | `FingerprintRepository` → `FingerprintService` | `audio_fingerprints`, `recognition_queue` |
| `SQLiteHelper` | `LyricsRepository` → `LyricsService` | `lyrics`, `lyric_lines`, `lyrics_fts` |
| `SQLiteHelper` | `SmartPlaylistEngine` | `smart_playlists` definitions/rules |
| `SQLiteHelper` | `WrappedAnalyticsEngine` | `listening_history`, `wrapped_snapshots` |

The `@Deprecated` annotation therefore does not make this database unused. Removing or
redirecting the helper before replacing these consumers would break feature persistence.

### 16.2 Active consumers of deprecated MediaIndex

| Persistence entry point | Confirmed consumer chain | Durable data touched |
|---|---|---|
| `MediaIndex` | `DuplicateDetectionService` → `DuplicateDetectionNotifier` / Riverpod provider | media index, hashes, duplicate groups |
| `MediaIndex` | `DuplicateDetectionService` → `DuplicateWorkflow` | duplicate scan results and stored groups |

The duplicate review UI/provider reads stored groups through this service. The separate
database is therefore still in the active application graph at this snapshot.

### 16.3 Playlist persistence is split across three models

1. `core/services/playlist_service.dart` stores manual playlist JSON under
   SharedPreferences key `mudoo_playlists`. Its `_persist()` catches and suppresses errors.
2. The same service stores smart-playlist definitions under `mudoo_smart_playlists`,
   then writes generated membership and playlist rows into `MudooDatabase` in a transaction.
3. `features/playlist/PlaylistService` → `PlaylistRepository` writes canonical
   `playlists` and `playlist_tracks`. A separate `PlaylistDao` also targets those tables
   but uses field names that do not match the inspected canonical schema.

These are not one repository or one transaction boundary. Before migration, identify which
screens/providers call each service, reconcile IDs and feature semantics, and select one
repository contract. Do not copy only the SQLite playlist rows while ignoring the JSON
manual-playlist store.

### 16.4 SharedPreferences settings remain active durable storage

Confirmed services and key families in this source snapshot:

- `UserSettingsService`: `setting_theme`, `setting_language`,
  `setting_crossfade`, `setting_normalization`, `setting_auto_stop`,
  `setting_default_speed`, `setting_sleep_timer`, `setting_skip_silence`,
  `setting_show_lyrics`, `setting_notif_controls`, `setting_hq_cover`,
  `setting_cache_limit_mb`, `setting_compact_mode`, `setting_widget_enabled`,
  `setting_haptic`, plus typed generic keys.
- `WidgetSettingsService`: `mudoo_widget_enabled_quick_actions`,
  `mudoo_widget_enabled_player_full`, `mudoo_widget_enabled_player_mini`.
- `PlayHistoryService`: `mudoo_play_stats` and `mudoo_recent_tracks`.
- `EqualizerService`: dedicated `eq_*` keys; `PersistenceEngine.flush()` invokes
  `EqualizerService.save()`.
- `PrefsManager`: generic SharedPreferences access, including app/session/playback state.

`PersistenceEngine` currently writes settings-change events to `MudooDatabase.settings`,
while `UserSettingsService` independently persists its typed settings to SharedPreferences.
This establishes two active settings mechanisms; whether every UI mutation emits the same
event is not proven by this pass. Do not assume the SQLite copy is complete or authoritative.

### 16.5 Additional blockers found

- `PlaylistService._persist()`, `PlayHistoryService` mutation/persist paths,
  `WidgetSettingsService`, and several legacy DAO methods suppress persistence errors.
  A future single-owner contract must make write failure observable to the initiating
  operation and must not signal success before commit.
- `SmartPlaylistEngine` depends on the feature database for saved definitions, even though
  another smart-playlist implementation exists in `core/services/playlist_service.dart`.
  Their rule models and refresh behavior must be compared before either is retired.
- `MediaIndex.getFavorites()` and `getRecentlyPlayed()` are not semantically equivalent
  to canonical favorite and event-history queries (see §15.2); a mechanical table copy will
  not correct these behavior differences.
- `PersistenceEngine` sequentially performs the PlayHistory SharedPreferences write and
  canonical SQLite write for playback/favorites. The duplicate write is confirmed; it is
  not an atomic dual-store transaction and error suppression can hide partial success.

**Call-graph exit status:** the major feature entry points above are now identified, but
screen/provider call sites, all generic `PrefsManager` keys, every Hive consumer, every
`SQLiteHelper` table consumer and all indirect/dynamic invocations still require a
repository-wide search or analyzer-assisted inventory. Runtime routing remains blocked.


## 17. Schema fingerprints and FTS integrity gate

### 17.1 What the current preflight actually fingerprints

Source: `lib/core/database/schema_compatibility.dart` and
`lib/core/database/database_preflight.dart` on branch
`fix/issue-13-sqlite-ssot-migration-plan`.

The read-only inspection currently captures:

- `PRAGMA user_version`;
- user-defined `sqlite_master` objects (`type`, `name`, `tbl_name`, SQL definition);
- column names from `PRAGMA table_info`;
- foreign-key declarations from `PRAGMA foreign_key_list`.

Its classifier recognizes only preliminary core signatures:
`canonicalCoreV2Signature` and `legacyDaoV1CoreSignature`, plus
`empty` and `unknown`. It does not currently expose dedicated profiles for
`SQLiteHelperV2` or `MediaIndexV1`. The classifier explicitly says it is
diagnostic only and not a migration gate.

The captured SQL object definitions can support later review of declared indexes,
triggers, CHECK clauses and virtual-table definitions, but the current result does
not normalize or compare their semantics. It also does not collect `PRAGMA
index_list` / `index_xinfo`, `PRAGMA table_xinfo`, `PRAGMA integrity_check`
or `PRAGMA foreign_key_check`. Those are additional validation requirements,
not claims that the current preflight has already performed them.

### 17.2 Four source identities must remain distinct

| Source identity | Open path rule | Schema version in source | Required fingerprint profile |
|---|---|---:|---|
| Canonical `MudooDatabase` | Documents directory + `mudoo_library.db` | 2 | Canonical V2, including FTS5/triggers/indexes |
| Legacy `DatabaseService` | Documents directory + `mudoo.db` | 1 | Legacy DAO V1, including legacy playlist/stats/classification tables |
| Feature `SQLiteHelper` | `getDatabasesPath()` + `mudoo.db` | 2 | SQLiteHelper V2, including FTS4 and feature queue tables |
| `MediaIndex` | `getDatabasesPath()` + `mudoo_media_index.db` | 1 | MediaIndex V1, including FTS4/hash/duplicate tables |

The two `mudoo.db` openers are different path rules. Their physical identity
must be established on a controlled Android device by resolving both absolute
paths and comparing canonical file identity. Filename equality alone is not proof
that they are the same file. The current preflight API accepts a path and inspects
one file; it does not discover these four paths or establish their relationship.

### 17.3 Confirmed canonical FTS rowid incompatibility with scanner IDs

**Severity: P0 candidate — must be reproduced with the app's exact sqflite /
Android SQLite runtime before assigning final incident severity.**

Source evidence on PR #127 head `c4a063d1b22ff207bcdc9b27ec67d85722c28870`:

- Canonical `tracks.id` is declared `TEXT PRIMARY KEY`.
- Canonical `tracks_fts` is an FTS5 external-content table declared with
  `content=tracks, content_rowid=id`.
- The `tracks_ai` trigger inserts `new.id` into the FTS5 integer `rowid`.
- `MediaScannerService._extractMetadata()` generates a new ID as
  ``<timestamp>_<16 hex characters>``, i.e. a timestamp, underscore
  and hexadecimal hash. This is not an integer rowid.
- The same canonical FTS design uses `playlists.id` and `lyrics.track_id`
  as FTS rowids; their declared storage types are TEXT as well.

**Isolated reproduction performed in this work:** Python's built-in SQLite
3.46.1 with FTS5 enabled, using the same essential external-content FTS5
configuration and insert trigger. Numeric and negative-numeric text IDs inserted
and joined successfully. A nonnumeric ID such as
`1790000000000_d41d8cd98f00b204` failed during the base-table insert trigger
with `sqlite3.IntegrityError: datatype mismatch`. A UUID-shaped ID failed too.
This is an isolated SQLite reproduction, not an Android/sqflite integration test.

**Impact if reproduced on the supported Android SQLite runtime:** a newly
scanned track can fail when the `tracks_ai` trigger attempts to write the
nonnumeric text ID as FTS5's integer rowid. Since `MediaScannerService`
queues new tracks in a batch, one such trigger failure may abort the batch
commit and prevent new tracks in that batch from being persisted. Lyrics and
playlist FTS triggers have the same text-ID-to-integer-rowid design exposure
for nonnumeric identifiers.

**Additional sqflite_common_ffi characterization (PR #134, 2026-12-07):** a test-only suite now uses the canonical FTS5 virtual-table definitions and insert-trigger constants from `database_schema.dart`, with minimal in-memory base-table fixtures preserving the relevant TEXT identifier columns. On `sqflite_common_ffi`, it confirms that the exact scanner-style track ID, `smart_<timestamp>` playlist IDs, and nonnumeric lyrics `track_id` values fail with a `DatabaseException` at their FTS5 insert triggers; a numeric legacy track ID succeeds. Failed inserts leave no base-table row. Both exact-head CI runs passed: push #47920627302 and PR #47920635276. This strengthens the earlier Python SQLite reproduction, but it remains FFI evidence, not Android `sqflite` plugin proof.

**Required next action before changing schema or IDs:**

1. Add an Android integration test using the exact canonical base-table schema,
   FTS definitions and triggers through the app's `sqflite` plugin. Include the
   scanner-generated ID, `smart_<timestamp>` playlist ID and nonnumeric lyrics ID.
2. Exercise insert, update, delete, FTS search and transaction rollback on the
   actual Android SQLite runtime.
3. Establish all ID generators and legacy ID formats for tracks, playlists
   and lyrics; do not assume every ID is numeric.
4. Choose and review a compatible FTS rowid design (for example, a stable
   integer surrogate key or a separately maintained integer FTS rowid mapping)
   without silently changing public/domain IDs.
5. Add migration/rebuild tests for existing FTS content, triggers and
   interrupted index rebuilds.
6. Keep runtime schema changes blocked until a versioned migration and
   rollback plan are reviewed and separately approved.

### 17.4 Fingerprint completeness and validation matrix

The following is the minimum structural snapshot required for each source file
before migration design is considered complete:

| Evidence | Current preflight | Required extension / independent check |
|---|---|---|
| Physical path and file identity | Caller supplies one path | Resolve all four path rules on Android; record canonical path, size and file hash without mutation |
| `user_version` | Captured | Compare against expected version and migration history |
| Tables/views/triggers/index SQL | User objects and SQL captured | Normalize and compare every object definition; include virtual tables and shadow-table handling |
| Columns | `table_info` names captured | Capture type, not-null, default, PK ordinal and hidden/generated columns using `table_xinfo` |
| Indexes | SQL definitions may appear in `sqlite_master` | Capture uniqueness, origin, partial predicate, ordered columns and collation with `index_list` / `index_xinfo` |
| Foreign keys | Declarations captured | Run `foreign_key_check` and record enforcement state |
| Integrity | Not run by preflight | Run `integrity_check` on an isolated read-only copy or controlled fixture; preserve original file |
| FTS | SQL definitions captured | Validate FTS version, tokenizer, content mode, rowid mapping, triggers, rebuild parity and search results |
| WAL/SHM | Not inspected by preflight | Validate safe snapshot/backup behavior with open handles and WAL sidecars on Android |
| Data-level invariants | Not inspected by preflight | Counts and per-domain digests; favorites, playlist order, history chronology, lyric edits/lines, queues and duplicate groups |

A source fingerprint should be a versioned structured artifact, not a single
column-name signature. It must identify the source opener/path rule and include
schema version, normalized object definitions, constraints, indexes, triggers,
FTS configuration and validation outcomes. It must never authorize a migration
by itself.

**Exit status:** schema fingerprint design gaps and a concrete FTS rowid
reproduction are now documented. No application schema, runtime code, database
file, device data or migration was modified.


### 17.5 Additional identity and hash-domain incompatibilities

A second nonnumeric identifier is created by the smart-playlist service:
`core/services/playlist_service.dart` constructs IDs with the
`smart_<timestamp>` format, then writes the definition/membership to the
canonical `playlists` / `playlist_tracks` tables. The canonical
`playlists_ai` trigger also writes `new.id` into FTS5's integer rowid.
This is another concrete execution path exposed to the same datatype mismatch,
not merely a hypothetical UUID import.

The track ID generators are not uniform across the application:

- `AudioTrack.generateId(path)` returns Dart's `path.hashCode.toString()`,
  a numeric string in the current implementation.
- `MediaScannerService._extractMetadata()` creates new canonical IDs in the
  `<timestamp>_<16 hex characters>` format, which is nonnumeric.
- Smart playlist definitions use the `smart_<timestamp>` format.
- Other legacy and feature repositories accept arbitrary string IDs; their
  complete ID-generation graph has not yet been established.

The hash fields also have distinct semantics and must not be merged by column
name alone:

| Source | Source-level hash description | Compatibility rule |
|---|---|---|
| Canonical `MediaScannerService._computeFileHash()` | MD5 of complete file bytes; fallback MD5 of path + size + modified timestamp when file reading fails | Mark the fallback as a different provenance/algorithm; it is not a content digest |
| `MediaTrack.fileHash` model in `MediaIndex` | Comment documents FNV-1a 32-bit of file bytes | Treat as a separate algorithm namespace; do not compare directly with canonical MD5 |
| Fingerprint feature model/engine | Earlier inspected implementation uses sampled FNV-1a 32-bit for a fingerprint lookup hash | Keep separate from both file-content MD5 and MediaIndex file hash |

**Required policy:** every hash value must carry algorithm, input scope
(full bytes / sampled bytes / path+size+mtime), and version/provenance. A
migration must not silently treat values named `file_hash` as equivalent.
If a canonical digest is required, recompute only from an accessible source file,
record failures explicitly, and never fabricate a digest for unavailable media.

**Current severity decision:** the FTS rowid issue remains a P0 candidate until
reproduced with Android `sqflite`; the Python SQLite reproduction is strong
evidence but not a substitute for that platform test. Hash-domain mixing is a
migration-integrity blocker and requires explicit namespacing/reconciliation
before duplicate detection is consolidated.


### 17.6 Review of the FTS rowid remediation candidate (PR #128)

**Source reviewed:** Draft PR [#128](https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/128), branch `work/p0-flutter-sdk-execution`, FTS implementation commit `87668a8a62f6afe69fe414fa10d53aa9b434941f`, latest branch head `e4fc257551930405a1dcaca07620753fdb2d8a91`. This is a broad 40-file PR based on `main`; the FTS changes must be evaluated independently and must not be treated as authorization to merge the full branch.

**Candidate correction confirmed in source:**

- `MEDIA_LIBRARY_DB_VERSION` is advanced from 2 to 3.
- External-content FTS tables for tracks, lyrics and playlists change their `content_rowid` mapping to SQLite's hidden integer `rowid`, rather than the text domain keys (`id` / `track_id`).
- Insert, update and delete triggers use `new.rowid` / `old.rowid`.
- The v3 upgrade drops and recreates only the derived FTS tables and their triggers, then repopulates the indexes from the relational tables using `rowid`. The code does not rewrite the track, playlist or lyric domain identifiers.
- Initial database creation treats FTS5 as optional and retains parameterized LIKE search as the fallback when the SQLite build reports that the FTS5 module is unavailable.

This is a technically plausible remediation for the nonnumeric-ID failure described in §17.3–17.5. It is preferable to coercing domain IDs into integers or changing public IDs.

**Evidence actually present in the candidate:**

- `test/core/database/fts_rowid_test.dart` uses an in-memory `sqflite_common_ffi` database.
- It inserts nonnumeric IDs (`track-a`, `playlist-a`) through the FTS triggers, joins FTS results through the base-table `rowid`, and checks that a track update removes the old indexed term and exposes the new one.
- This verifies the core rowid mapping on the FFI SQLite implementation. It is not an Android `sqflite` plugin test and does not prove behavior on the Android device/runtime matrix.
- This test covers fresh-schema creation and update-trigger behavior only. It does not invoke the actual v2→v3 `onUpgrade` callback, test rollback/interruption, or exercise the FTS5-unavailable fallback.

**Validation gaps before accepting the remediation:**

1. Add an Android integration test using the actual `sqflite` plugin and an isolated temporary/in-memory database; include the scanner's exact `<timestamp>_<16 hex characters>` track ID and `smart_<timestamp>` playlist ID formats.
2. Cover insert, update and delete triggers for tracks, playlists and lyrics; verify search joins, row counts and FTS/base-table parity.
3. Exercise the v2→v3 upgrade against a copied synthetic v2 database containing existing tracks, playlists, lyrics and FTS objects; verify that relational rows and IDs remain byte-/value-equivalent while the derived FTS indexes are rebuilt.
4. Exercise v1→v3 upgrade, FTS5-unavailable fallback, failure during index rebuild, transaction rollback and reopening after interruption.
5. Validate the actual SQLite/FTS5 capability on the supported Android API/device matrix. FFI success alone is insufficient.
6. Keep any schema-version change and migration code in a Draft candidate until the migration/rollback review is complete. Do not execute it against user databases or devices in this phase.

**Separate CI/CD safety finding:** the earlier PR #128 QA workflow contained a Firebase App Distribution job on pushes to `main`. That job was removed from the current PR #128 branch head `e4fc257` on 2026-12-07; its APK remains an internal CI artifact. The `main` branch itself still contains the automatic distribution job until a reviewed CI-safety PR is merged (PR #132 or an equivalent). Preserve the removal when reconciling branches and do not merge a workflow that reintroduces distribution.

**Decision:** retain PR #128 as a reference implementation only. The FTS rowid design is a promising candidate, not an Android-validated fix. Porting it requires a focused diff, the platform/migration tests above, and a separate review; do not merge the broad PR #128 as a shortcut.

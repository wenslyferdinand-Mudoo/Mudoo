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

# MUDOO DATABASE SSOT AUDIT — Issue #13

Date: 2026-11-19
Auditor: Devin (read-only audit + remote inspection via `git show`)

---

## 1. GIT SYNCHRONIZATION STATUS — BLOCKED

| Item | Value |
|---|---|
| Local branch | `main` |
| Local HEAD | `8de755c5fc519f31df3587c2ba3d0c78c1c03067` |
| Remote `origin/main` | `844487ef8e9de981b1d03a7ab37f37fb329ec25a` (PR #123 merge) |
| Divergence | Local has 2 commits not on remote (`8de755c`, `f7a477f`); remote has ~22 commits not local |
| Working tree | DIRTY: 5 modified files + 6 untracked paths |

**Synchronization was NOT performed.** Per instructions, uncommitted changes + diverged history = stop and report. No fast-forward is possible (histories diverged, not ancestor). Overlapping files modified on both sides guarantee conflicts:

- `lib/core/database/database_schema.dart` (local: v6 + `migration_checkpoints`; remote: v2, different table set)
- `lib/core/database/database_service.dart` (local: v6 migration; remote: v2 `_onUpgrade`)
- `lib/core/services/local_share_service.dart`, `test/local_share_service_crypto_test.dart` (local crypto refactor vs remote AES-GCM hardening)

**Uncommitted local changes (preserved, not touched):**
- Modified: `database_schema.dart`, `database_service.dart`, `local_share_service.dart`, `mini_player_widget.dart`, `local_share_service_crypto_test.dart`
- Untracked: `lib/core/crypto/`, `lib/core/services/{backup_restore_service,migration_coordinator,migration_diagnostics}.dart`, `test/core/crypto/`, `test/migration/`

## 2. PR #123 REVIEW (remote, verified via `git show`)

PR #123 "Prevent data loss on SQLite open failure" modified `lib/services/database_service.dart`:

- `initialize()` no longer calls `_resetDatabase()` on open failure; it logs and **rethrows** — the destructive auto-recovery path is removed from the automatic path.
- `resetDatabase()` remains but is documented as destructive, caller-decided only.
- Added `DatabaseService.forTesting` with injected `documentsDirectoryProvider`/`databaseOpener`.
- New test `test/services/database_service_recovery_test.dart` + CI workflow `.github/workflows/sqlite-regression.yml`.

**Impact on Issue #13:** the worst data-loss vector (silent delete+recreate on corruption) is already closed remotely for the legacy service. `MudooDatabase` never had such a path.

## 3. DATABASE INVENTORY — REMOTE `origin/main` (authoritative)

| DB file | Path | Version | Service | Tables (ordinary / FTS) |
|---|---|---|---|---|
| `mudoo_library.db` | `getApplicationDocumentsDirectory()` | **2** | `MudooDatabase` (`lib/core/database/`) | 13 / 3 FTS5 |
| `mudoo.db` | `getApplicationDocumentsDirectory()` | 1 | legacy `DatabaseService` (`lib/services/`) | 7 / 0 |
| `mudoo.db` | `getDatabasesPath()` | 2 | `SQLiteHelper` (`lib/core_engine/storage/`) | 14 / 1 FTS4 |
| `mudoo_media_index.db` | `getDatabasesPath()` | 1 | `MediaIndex` (@Deprecated) | 4 / 1 FTS4 |
| (tables inside legacy `mudoo.db`) | — | — | `RecognitionQueueService` | +2 (`audio_fingerprints`, `recognition_results`) |

**Remote `MudooDatabase` schema (v2):** `tracks, albums, artists, genres, playlists, playlist_tracks, listening_history, listening_analytics, lyrics, metadata_cache, audio_fingerprints, scan_jobs, settings` + FTS5 `tracks_fts, lyrics_fts, playlists_fts`. Config: WAL, synchronous=NORMAL, cache 2MB, foreign_keys=ON.

**Local-only divergence (uncommitted):** local working tree has MudooDatabase v5 + uncommitted v6 = 17 ordinary tables (adds `lyric_lines`, `smart_playlists`, `artwork_covers`, `migration_checkpoints`). **Remote v2 does NOT contain these tables.** Any canonical-DB decision must reconcile this schema fork first.

## 4. CONFIRMED PROBLEMS (remote source evidence)

### P0 — FTS5 rowid mapping is broken on ALL THREE external-content tables
`lib/core/database/database_schema.dart` (remote):
- `tracks_fts`: `content=tracks, content_rowid=id` — but `tracks.id` is **TEXT**. FTS5 rowid requires INTEGER; triggers insert `new.id` (TEXT) into rowid → insert/update/delete triggers will fail or mis-map.
- `playlists_fts`: same defect (`playlists.id` TEXT).
- `lyrics_fts`: `content_rowid=track_id` — `lyrics.id` is INTEGER PK but rowid mapped to `track_id` (TEXT) → broken join; lyric search cannot work correctly.
- SQLiteHelper's `lyrics_fts` is FTS4 with `song_id, content` (different, also suspect).

### P1 — Two parallel playlist persistence stacks (remote)
- `lib/core/services/playlist_service.dart`: SharedPreferences JSON + MudooDatabase (smart playlists only). Imported by `playlist_repository_impl.dart`.
- `lib/features/playlist/services/playlist_service.dart` → `features/playlist/repositories/playlist_repository.dart` → `MudooDatabase`. Consumed via `lib/providers/playlist_provider.dart`.
- Clean-Architecture playlist layer (`data/repositories/playlist_repository_impl.dart`, `domain/repositories_interfaces/i_playlist_repository.dart`, `domain/usecases/playlist/*`) exists remotely but `git grep` shows references ONLY inside those 3 files → **dead code** (verified, not assumed).

### P1 — Lyrics split-brain (remote)
- `lib/features/lyrics/lyrics_repository.dart` imports `SQLiteHelper` → writes `lyrics`/`lyric_lines`/`lyrics_fts`(FTS4) in `mudoo.db` @ Databases path.
- `MudooDatabase` also has `lyrics` + `lyrics_fts`(FTS5) — likely unused remotely for lyrics.

### P1 — Favorites/history/playcount in SharedPreferences, not SQLite
- `PlayHistoryService` (remote, unchanged): keys `mudoo_play_stats` (JSON), `mudoo_recent_tracks` (List). Comment says "jamais en DB pour éviter les crashs".
- `PersistenceEngine` routes `FAVORITE_ADDED/REMOVED` → `PlayHistoryService.setFavorite` + legacy `DatabaseService.addFavorite` (dual write).
- Hive boxes (`favorites, history, preferences, stats, cache`) initialized in `InitializationManager` step 4 but no verified UI consumer found remotely — **needs runtime confirmation** before declaring dead.

### P2 — Scanner architecture has 3 layers (remote)
- `lib/services/music_scanner_service.dart`: filesystem walk + metadata extraction → in-memory `List<AudioTrack>`.
- `lib/services/media_library_service.dart`: wraps scanner, caches tracks in memory.
- `lib/core/services/media_scanner_service.dart`: persistent indexing via `MudooDatabase` (`_database = MudooDatabase()`).
- Track identity: need field-level check of `AudioTrack.id` generation (not fully verified — flagged).

### P2 — DAO layer exists but unverified consumers
- `lib/data/local/db/dao/track_dao.dart`, `playlist_dao.dart` use `MudooDatabase`.
- `lib/data/local/db/migrations/migration_v1.dart` defines a SEPARATE v1 schema (`tracks, playlists, playlist_tracks, listening_stats`) — its runner/wiring not verified.

## 5. STORAGE PATH MAP (remote)

```
Documents dir:  mudoo_library.db (MudooDatabase v2)
                mudoo.db           (legacy DatabaseService v1)
Databases dir:  mudoo.db           (SQLiteHelper v2)   ← same filename, different file!
                mudoo_media_index.db (MediaIndex, deprecated)
Hive:           favorites, history, preferences, stats, cache
SharedPreferences: mudoo_play_stats, mudoo_recent_tracks, db_pref_*, db_user_profile, +32 services
```

## 6. MIGRATION SOURCE→TARGET MATRIX (proposed, NOT implemented)

| Data | Source(s) verified | Target | Identity | Status |
|---|---|---|---|---|
| Tracks | MudooDatabase.tracks; legacy tracks; SQLiteHelper has none (only song_id refs); MediaIndex.media_tracks | MudooDatabase.tracks | `tracks.id` TEXT + `file_hash`/`path` | Mapping OK; dup detection needed |
| Playlists | MudooDatabase.playlists; legacy playlists; SQLiteHelper.playlists; SharedPreferences (core playlist_service JSON) | MudooDatabase.playlists | playlist `id` TEXT | **3+ sources, merge rule required** |
| Playlist relations | playlist_tracks (MudooDB, legacy); playlist_songs (SQLiteHelper) | playlist_tracks | (playlist_id, track_id, position) | Schema differs (INTEGER vs TEXT ids) |
| Favorites | SharedPreferences (PlayHistoryService); legacy listening_stats.favorite; SQLiteHelper.favorites; Hive favorites; tracks.is_favorite | tracks.is_favorite | track_id | **5 sources — precedence undefined** |
| Listening history | PlayHistoryService recent list; legacy listening_stats; SQLiteHelper.listening_history; MudooDB.listening_history | listening_history | (track_id, played_at) | Event-level dedup required |
| Play counts | PlayHistoryService stats JSON; legacy listening_stats.play_count; tracks.play_count | tracks.play_count | track_id | MAX merge candidate |
| Lyrics | SQLiteHelper.lyrics/lyric_lines/lyrics_fts(FTS4); MudooDB.lyrics(+broken FTS5) | MudooDatabase.lyrics | track_id | is_user_edited precedence |
| Artwork | SQLiteHelper has no artwork_covers remotely; local v5 adds it; MetadataService SharedPreferences | TBD — verify remote consumers | track_id/uri | **Unknown mapping — do not invent** |
| Fingerprints | SQLiteHelper.audio_fingerprints + recognition_queue; RecognitionQueueService tables in legacy mudoo.db; MudooDB.audio_fingerprints | MudooDatabase.audio_fingerprints | file_hash/song_id | Schema differs |
| Preferences | SharedPreferences (many keys); legacy user_preferences; Hive preferences; MudooDB.settings | settings | key | Key inventory required |

## 7. RISKS RANKED

1. **Schema fork local↔remote** on `database_schema.dart`/`database_service.dart` — must be resolved before ANY migration code.
2. **FTS5 broken rowid mappings** — search features silently broken or erroring; fix requires surrogate INTEGER rowid or remap, with triggers rebuilt.
3. **Two `mudoo.db` files** in different directories — partition risk already realized.
4. **Favorites in 5 places** — any migration must define precedence or data is lost/duplicated.
5. **Playlist dual stack** — UI may read one stack while writes go to another.
6. **Hive initialized but consumers unverified** — cannot migrate what isn't proven read.

## 8. RECOMMENDED CANONICAL ARCHITECTURE (proposal only)

- Canonical: `MudooDatabase` (`mudoo_library.db`) — but FIRST reconcile local v5/v6 vs remote v2 schema fork; decide version lineage.
- Keep `mudoo.db` filename question open: Issue #13 says `mudoo.db` but production data lives in `mudoo_library.db` — filename is not the contract; schema+data are.
- Do NOT delete any source until post-migration validation + explicit approval.

## 9. TEST PLAN (not yet executed)

Fresh install; upgrade v1→v2; upgrade with legacy mudoo.db present; partially-completed migration; duplicate tracks/playlists; missing audio files; corrupted DB (post-PR123 behavior: preserve + rethrow); interruption mid-migration; restart; rollback; FTS5 insert/update/delete/rebuild; favorites/history counts.

Commands to run when implementation approved: `flutter analyze --no-fatal-infos`, `flutter test test/services/database_service_recovery_test.dart`, `flutter test test/features/fts_hardening_test.dart`, plus new migration tests.

## 10. UNRESOLVED QUESTIONS / BLOCKERS

1. **Sync blocked** — need decision: commit/stash local crypto+migration WIP, or discard? Local commits `8de755c`,`f7a477f` diverge from remote; rebase/merge strategy needed.
2. Remote MudooDatabase is v2 while local tree claims v5 — which lineage is authoritative for existing installs?
3. Are Hive boxes actually read by any UI path remotely? (Not proven either way.)
4. Which playlist service does `playlist_provider.dart` actually consume?
5. `migration_v1.dart` — who executes it? Separate DB or dead code?
6. Scanner→SQLite write path: does `core/services/media_scanner_service.dart` actually persist, and do the two scanners coexist at runtime?

**No migration code was implemented. No database was opened or modified. No test was executed in this audit.**

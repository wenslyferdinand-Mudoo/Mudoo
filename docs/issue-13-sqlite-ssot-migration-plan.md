# Issue #13 — SQLite SSOT consolidation and safe migration

**Status:** Phase 0 (architecture decision and migration guardrails)  
**Target:** `mudoo.db`  
**Canonical implementation:** `MudooDatabase` under `lib/core/database/`  
**Scope:** Issue #13 only. No user-library data is accessed or modified by this work.

## Decision

- Canonical database filename: `mudoo.db`. This is the existing filename used by the legacy `DatabaseService`; adopting it avoids abandoning the established file.
- Canonical service: `MudooDatabase` in `lib/core/database/database_service.dart`.
- The historical `DatabaseService` must become a compatibility facade over the canonical service, with no independent SQLite connection.
- DAOs must be reconciled with the canonical schema before they are routed to it. DAO failures must not be silently treated as successful writes.
- `mudoo_library.db` is a migration source only. It must remain intact until migration, row-level reconciliation, integrity checks, backup/restore, and rollback have been demonstrated.
- Hive favorites, history, statistics and preferences are staged for migration. Cache remains ephemeral and is not required to migrate into SQLite.
- No merge until migration tests, data-preservation tests, static checks, and required CI are green.

## Audit observations (from source review)

- `MudooDatabase` currently opens `mudoo_library.db` and uses schema version 2.
- Legacy `DatabaseService` opens `mudoo.db` and has its own version-1 schema/connection.
- `MigrationV1` DAO schema differs from the core schema: tracks and playlists use incompatible column names/constraints.
- `TrackDao` writes fields such as `album_art_path` but the core tracks table includes `cover_art_path`; the core table also requires `file_hash`, which the DAO row mapper does not appear to provide.
- `PlaylistDao` row fields must be reconciled with the core playlist columns before switching.
- The legacy service and `PersistenceEngine` still have callers that persist playback/favorites/preferences through the legacy service.
- `HiveDatabaseService` stores favorites, history, preferences, play counts and cache in separate boxes.

These are source-level observations only. The physical databases on user devices have not been inspected, and their contents/schema cannot be assumed.

## Implementation sequence

### Phase 0 — Guardrails and inventory (this PR)
- Record canonical filename/service decision.
- Enumerate database entry points, callers, tables, DAO contracts, Hive boxes and migration sources.
- Define safety criteria and explicit non-destructive rules.

### Phase 1 — Canonical open and schema compatibility
- Implement safe database selection/opening for `mudoo.db`.
- Detect schema version and table/column signatures before any migration.
- Do not run schema-changing logic against an unknown or unsupported signature.
- Ensure migrations are transactional where SQLite permits; use backup-copy + atomic replacement strategy for file-level migrations.
- Align canonical schema with DAO contracts using additive, versioned migrations. Avoid destructive rebuilds.
- Make DAO write errors visible to callers/tests instead of swallowing them.

### Phase 2 — Legacy-service facade
- Replace independent connection in `DatabaseService` with adapter/facade methods delegating to `MudooDatabase`.
- Preserve existing public methods and call sites during transition.
- Add compatibility tests proving each facade method maps to canonical tables and no second database is opened.

### Phase 3 — Secondary SQLite reconciliation
- Inventory `mudoo_library.db` and all other SQLite files at runtime.
- Build read-only migration/import tooling with source and destination backups.
- Import rows with stable identifiers and conflict policy documented per entity.
- Verify counts, foreign keys, uniqueness, hashes where available, and representative record comparisons.
- Keep source database untouched. No deletion or automatic cleanup.

### Phase 4 — Hive migration
- Migrate favorites, history, stats and durable preferences with idempotent import markers.
- Keep Hive boxes read-only as migration sources until post-migration verification and rollback window expire.
- Do not migrate transient cache.
- Test interruption/restart, repeated migration, duplicate records, malformed entries and rollback.

### Phase 5 — Verification / release gate
Required tests:
- Fresh install creates canonical `mudoo.db` with expected schema.
- Legacy `mudoo.db` schema versions open without loss.
- `mudoo_library.db` import is idempotent and non-destructive.
- Hive import is idempotent and preserves favorites/history/play counts/preferences.
- Migration interruption and restart are safe; rollback and restore are verified.
- Track, playlist, playlist-track, favorites, history, statistics, lyrics, artwork references, fingerprints and settings reconciliation checks pass.
- SQLite `integrity_check` and `foreign_key_check` pass.
- DAO insert/query/update/delete and legacy facade behavior pass.
- Flutter analyze, unit/integration tests, and CI must be green.

## Absolute prohibitions

- Never delete, truncate, reset, overwrite or rename `mudoo_library.db` or `mudoo.db` as automatic recovery.
- Never run migration directly against a user's database without a verified backup and recoverable rollback.
- Never mark migration complete based only on successful open or matching row counts.
- Never merge this work while tests are absent, flaky, bypassed (`|| true`), or failing.
- Never access production/user music data as part of this PR.

## Progress log

- Phase 0: branch created; decision and guardrails documented.
- Phase 1 (partial): added a read-only schema-signature classifier at `lib/core/database/schema_compatibility.dart` and unit tests for empty, canonical V2, legacy DAO V1, partial/mixed, and unrelated table signatures.
- These tests have been authored but **not executed** in a Flutter/Dart environment.
- Phase 1 remains incomplete: classifier is not yet wired into database opening, canonical filename is not switched, and no automatic schema migration is enabled. This is intentional until open-path integration and fixtures are validated.


## Follow-up audit — schema signatures and open-path risk (2026-11-20)

A deeper read of `database_schema.dart`, `database_service.dart`, `MigrationV1`, `TrackDao`, and `PlaylistDao` reveals that Phase 1's first classifier is **not yet a reliable safety gate**:

- The current canonical classifier checks only a small subset of required columns in `tracks` and `playlists`; it does not verify all canonical tables, indexes, FTS virtual tables, triggers, constraints, or the SQLite user_version. A partial database could be misclassified as canonical.
- Its `legacyDaoV1` label describes the schema in `MigrationV1` (DAO-style tracks/playlists), not the distinct historical schema opened by the legacy `DatabaseService` at `mudoo.db`. These layouts must not be conflated.
- The current `MudooDatabase` open path uses sqflite `version: 2` with `onUpgrade`. That callback performs ALTERs, FTS rebuilds and inserts; therefore, inspecting after versioned opening would be too late to protect an unknown/partial schema.
- DAO writes are still caught/logged by `TrackDao` and `PlaylistDao`; some methods return empty/null defaults on failure, making persistence failures indistinguishable from missing data to callers.
- The core track schema requires `file_hash` and uses `cover_art_path`; TrackDao currently writes `album_art_path` and omits `file_hash`. PlaylistDao uses legacy fields that do not match the canonical playlist schema. These are concrete compatibility blockers.

### Corrective work sequence
1. Treat the existing classifier as a non-authoritative prototype; do not wire it to opening or migrations.
2. Inventory exact schemas for all database creators/openers and construct full schema fingerprints from checked-in SQL, including tables, required columns, SQLite user_version, and FTS/trigger/index expectations.
3. Research and verify the sqflite API/path that allows opening an existing SQLite file without invoking versioned upgrade callbacks before read-only inspection. Do not assume API semantics; document the exact approach and test it.
4. Build temporary SQLite fixtures for each checked-in schema generation and unknown/partial layouts; exercise read-only inspection, opening decisions, and no-write assertions.
5. Fix DAO/core schema contract only with additive/versioned compatibility strategy and tests; persistence errors must be surfaced or represented as explicit failure, not swallowed.
6. Only then design the backup/migration/canonical filename switch. Keep this PR draft and unmerged.

### Progress update
- Phase 0: decision and non-destructive constraints complete.
- Phase 1: partial groundwork only; classifier and unit tests authored, not executed, and now explicitly flagged as insufficient for safe runtime gating.
- Additional source audit: open-path migration callback risk and DAO error masking/column mismatch documented.
- No runtime files, databases, music files, device data, or `main` branch were changed. No migration or Dart/Flutter tests were run.


## API research — read-only preflight route

The official sqflite API documentation confirms an `openReadOnlyDatabase(path)` API. The docs describe it as opening a database read-only and state that `readOnly: true` ignores other open parameters/callbacks; this supports investigating a read-only preflight using that API before opening the writable versioned database. This is **not yet implemented or runtime-tested**. The implementation must still verify that it handles absent files and schema inspection safely, closes the read-only handle, and avoids opening a writable database until classification passes.




## Phase 1 implementation update — read-only preflight foundation (2026-11-20)

### Product constraints confirmed from the Mudoo landing page
The supplied landing page was fetched successfully (HTTP 200). Its published product positioning describes Mudoo as an offline-first Android audio player, with no streaming dependency; local playback and library organization; adaptive/AI-assisted organization; and a privacy promise that listening analytics, favorites, and history remain on-device. The database consolidation must preserve those properties: local-first operation, no dependency on network availability for core playback/library access, and no transfer of listening history or private library content as part of this persistence refactor. The landing page also advertises Android 7.0+, while the repository profile/roadmap currently targets a newer baseline; platform minimum must be reconciled separately before making compatibility claims.

### Code added on the dedicated branch
- Added `lib/core/database/database_preflight.dart`.
- The preflight checks file existence before attempting an open.
- Existing files are opened using sqflite `openReadOnlyDatabase(path, singleInstance: false)`; no schema version or migration callback is supplied.
- It reads `PRAGMA user_version` and the existing read-only table/column inspection, then closes the inspection handle.
- Missing and unreadable files are explicit outcomes. The helper never creates, upgrades, repairs, copies, renames, or deletes a database.
- The result is diagnostic only: every result requires manual review; a recognized signature is not migration approval.
- Renamed the previous `legacyDaoV1` profile to `legacyMigrationV1` to avoid falsely implying it represents the distinct historical `DatabaseService` database.
- Added tests for missing-file behavior (including proving the opener is not called) and unreadable-open behavior.
- Added SQL signature fixtures for canonical V2, DAO MigrationV1, and unknown/partial layouts.

### Verification and remaining limitations
- Official sqflite API docs confirm `openReadOnlyDatabase` is the read-only API; its implementation delegates to `openDatabase(readOnly: true)`. The preflight does not supply `version` or callbacks. See https://pub.dev/documentation/sqflite/latest/sqflite/openReadOnlyDatabase.html and https://pub.dev/documentation/sqflite/latest/sqflite/openDatabase.html.
- Dart/Flutter tests and analyzer have **not** been executed in this environment. The SQL signature fixtures are committed but are not yet exercised by a real SQLite FFI integration test; that remains required.
- The profile classifier remains intentionally conservative/provisional. The distinct historical `DatabaseService` schema still needs its complete exact fingerprint; do not treat it as recognized.
- The helper is not wired into `MudooDatabase.database` yet. No runtime open behavior changed, and no migration or write path is enabled.
- No production/device database or music data was opened or accessed.


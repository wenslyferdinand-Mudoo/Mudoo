# Issue #13 — SQLite SSOT consolidation and safe migration

**Status:** Phase 0 complete; Phase 1 diagnostic groundwork only  
**Candidate filename (not approved):** `mudoo.db`  
**Intended persistence service:** `MudooDatabase` under `lib/core/database/`  
**Scope:** Issue #13 only. No user-library data is accessed or modified by this work.

## Decision — conditional target, no filename switch authorized

- **No database filename is currently approved as the replacement canonical file.** In particular, `mudoo_library.db` must not yet be replaced by `mudoo.db`.
- `mudoo.db` remains a candidate target because the historical `DatabaseService` already uses it; that fact alone is not evidence that its schema or contents are authoritative or safe to adopt.
- `MudooDatabase` remains the intended single persistence service, but its runtime open path must not be changed until the release gates below are satisfied.
- The historical `DatabaseService` must eventually become a compatibility facade, but only after all existing public methods and DAO contracts are reconciled and tested.
- DAOs must be reconciled against verified schema generations. Persistence failures must be surfaced explicitly; they must never be silently converted into success, empty results, or missing records.
- Both `mudoo_library.db` and `mudoo.db` are protected user-data sources. Neither may be overwritten, renamed, truncated, deleted, or auto-repaired during this work.
- Hive favorites, history, statistics and durable preferences are additional protected data sources. Cache remains a separate classification and must not be discarded until its lifecycle is documented.
- This PR remains draft and unmerged. No runtime migration or filename switch is authorized.

### Mandatory authorization gates for any future canonical-file decision

A future proposal must provide evidence for **every** gate, with reproducible tests and review artifacts:

1. **Schema inventory:** exact fingerprints for every historical creator/opener and version, including tables, columns, nullability, defaults, primary/foreign keys, indexes, triggers, FTS objects and `PRAGMA user_version`. Unknown or mixed signatures must fail closed.
2. **Backup:** consistent SQLite backup/snapshot procedure for each source, including WAL/SHM handling, integrity verification, protected backup retention and proof that the source remains byte-for-byte/logically unchanged.
3. **Restore and rollback:** restore tested from the produced backup into an isolated temporary location; prove the restored DB opens and passes checks. Demonstrate interruption recovery and rollback without touching source files.
4. **Integrity:** `PRAGMA integrity_check`, `PRAGMA foreign_key_check`, table-level counts, stable-ID reconciliation, uniqueness checks and representative row/content-hash comparisons where available.
5. **DAO contract:** every DAO read/write path tested against the proposed schema, including CRUD, relationships, transactions, error propagation and compatibility-facade behavior. No swallowed write failures.
6. **Data-source reconciliation:** deterministic, idempotent import policy for both SQLite files and Hive durable data, with conflict handling and proof that favorites, history, play counts, playlists, metadata, artwork references and settings are preserved.
7. **Operational safety:** explicit feature flag/rollout and rollback plan; no automatic deletion or cleanup; no network dependency introduced into core offline playback/library access; private listening history and library contents remain on-device.
8. **Verification:** Flutter analyzer, unit/integration tests, fixture-based SQLite tests, CI and independent code review all pass on the exact proposed commit.

A passing preflight, a successful database open, matching row counts, or a green build alone is **not** sufficient authorization. The filename decision requires a separate reviewed approval after all gates pass.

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
- Record conditional architecture decision; do not approve a canonical filename yet.
- Enumerate database entry points, callers, tables, DAO contracts, Hive boxes and migration sources.
- Define safety criteria and explicit non-destructive rules.

### Phase 1 — Read-only inventory and schema compatibility (no runtime activation)
- Inventory and fingerprint all historical schemas without changing production open behavior.
- Detect schema version and complete table/object signatures before designing any migration.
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



## Architecture decision record — data preservation is the release gate (2026-11-20)

**Decision:** Defer the canonical SQLite filename switch. Do not replace `mudoo_library.db` with `mudoo.db` at this stage.

**Rationale:** Source inspection has identified distinct database openers and incompatible schema contracts. The actual device databases have not been inspected, and no verified backup/restore, complete integrity suite, or DAO compatibility evidence exists yet. Selecting a filename before those facts are established would create avoidable data-loss risk.

**Current implementation boundary:** The read-only preflight is diagnostic groundwork only. It is not connected to the production open path, does not authorize writes, and does not trigger migrations. The branch may add isolated fixtures and tests, but must not modify production database files or user library content.

**Reconsideration condition:** Reopen this decision only when every mandatory gate in the Decision section has reproducible passing evidence on the exact reviewed commit. Until then, both database files and Hive durable stores remain protected sources.


### Senior-level hardening update (2026-11-20)
- Formalized the filename decision as **deferred**: `mudoo.db` is a candidate only, not the approved canonical database. Both existing SQLite files remain protected sources.
- Added eight mandatory evidence gates covering full schema fingerprints, backup, restore/rollback, integrity, DAO contracts, SQLite/Hive reconciliation, offline/privacy guarantees and exact-commit verification.
- Hardened `DatabasePreflight`: filesystem inspection failures now return an explicit unreadable result; read-only handle close failures are captured and cannot silently override the inspection outcome. A close failure prevents the result being reported as successfully inspected.
- Added a test for filesystem inspection failure. Existing tests and fixtures remain authored but unexecuted.
- No production database open path, database filename, migration, DAO routing, Hive store, or `main` branch was changed.
- PR #124 remains draft and must not be merged. Its mergeability status must be rechecked after GitHub recalculates branch checks.

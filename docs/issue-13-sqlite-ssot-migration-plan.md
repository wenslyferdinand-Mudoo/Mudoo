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

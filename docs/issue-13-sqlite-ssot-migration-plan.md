# Issue #13 — SQLite SSOT consolidation and safe migration

**Status:** Phase 0 complete; Phase 1 diagnostic groundwork only  
**Canonical filename:** not approved  
**Intended persistence service:** `MudooDatabase` under `lib/core/database/`  
**Scope:** Issue #13 only. No user-library data is accessed or modified by this work.

## Decision — no filename switch or runtime migration authorized

- No database filename is currently approved as the replacement canonical file. In particular, do not replace `mudoo_library.db` with `mudoo.db`.
- Both SQLite files and Hive durable stores remain protected data sources.
- `MudooDatabase` remains the intended persistence service, but runtime opening, DAO routing, and schema migration must not change until every release gate is evidenced.
- Historical schemas must be fingerprinted by exact `user_version`, tables, columns, constraints, indexes, triggers, FTS objects, and foreign keys. Unknown or mixed layouts fail closed.
- This PR remains Draft and unmerged.

## Mandatory authorization gates

1. Exact schema inventory for every database creator/opener and historical version.
2. Consistent source backup, including WAL handling, with independent integrity verification.
3. Restore and interruption rollback proven in isolated temporary databases.
4. `PRAGMA integrity_check`, `foreign_key_check`, stable-ID reconciliation, uniqueness and content comparisons.
5. Every DAO read/write contract tested, including error propagation and compatibility-facade behavior.
6. Deterministic, idempotent reconciliation of all SQLite and Hive durable data.
7. Explicit rollout/rollback plan preserving offline playback and on-device privacy.
8. Analyzer, unit/integration tests, SQLite fixture tests, CI and independent review green on the exact candidate commit.

A successful open, a partial signature match, matching row counts, or a green repository-structure guard alone is not sufficient.

## Current diagnostic implementation

### `database_preflight.dart`
- Checks file existence before attempting SQLite open.
- Uses `openReadOnlyDatabase(path, singleInstance: false)`; no schema version or migration callbacks are passed.
- Never creates, upgrades, repairs, copies, renames, or deletes a database.
- Missing, unreadable, and close-failure states are explicit. All outcomes require manual review.
- It is not wired into the production database open path.

### `schema_compatibility.dart`
- Classifies only preliminary core column signatures. Enum names explicitly say “core signature” to avoid implying complete schema recognition.
- Captures `PRAGMA user_version`.
- Captures all user-defined SQLite schema objects from `sqlite_master` (tables, indexes, triggers, views and their SQL definitions).
- Captures table columns and declared foreign-key relationships.
- This remains diagnostic evidence, not a migration authorization gate. It does not yet prove table constraints, index semantics, trigger behavior, FTS correctness, or data integrity.

### Tests and fixtures
- Unit tests cover empty, preliminary canonical core signature, preliminary legacy DAO core signature, partial/mixed and unrelated/extra-table signatures.
- Preflight tests cover missing files, filesystem errors, read-only open errors, successful schema inspection, the read-only SQL allowlist, and close failures.
- A Python standard-library SQLite check executes all three SQL fixtures in isolated in-memory databases and verifies `user_version` plus expected columns.
- The same check opens a temporary fixture database in SQLite read-only mode, confirms writes are rejected, and compares the file hash before and after.
- These native SQLite checks do **not** exercise sqflite's platform implementation or prove Android/WAL side-effect behavior; dedicated sqflite integration tests remain required.
- Flutter/Dart analyzer and tests must pass on the exact candidate commit before this phase is considered validated.

## Known blockers

- The local WIP schema provided by the owner reports DB-A `MEDIA_LIBRARY_DB_VERSION = 6`, with migrations below versions 2 through 6. The remote `main` snapshot previously inspected was version 2. These are divergent source states; do not overwrite or reconcile them blindly.
- It is not yet established whether DB-A versions 3–6 were ever distributed or executed on user devices.
- The historical `DatabaseService`, `SQLiteHelper`, and media-index databases have distinct schemas and need independent fingerprints.
- FTS5 rowid/content/trigger definitions need real SQLite fixture execution before any repair proposal.
- DAO/schema mismatches and swallowed persistence errors remain unresolved.
- Backup, restore, integrity, idempotent import, Hive reconciliation, and rollback have not been implemented or validated.

## Prohibited until all gates pass

- No filename switch.
- No production runtime preflight integration.
- No automatic migration or repair.
- No deletion, truncation, reset, overwrite, rename, or cleanup of SQLite/Hive data.
- No merge of this PR.
- No work on later roadmap priorities.

## Progress log

- Phase 0 guardrails and conditional architecture decision documented.
- Corrected Flutter test import in `schema_compatibility_test.dart`.
- Clarified that preliminary schema profiles are diagnostic only.
- Expanded read-only inspection to include `user_version`, SQLite schema object definitions, table columns and foreign-key declarations.
- Updated preflight to use one schema snapshot rather than querying `user_version` twice.
- Added coverage for a partial canonical signature accompanied by unrelated tables and a view-only database that must remain `unknown`.
- Added a Python/SQLite fixture validator and CI step for isolated schema and read-only write-rejection checks.
- No production open path, filename, migration, DAO routing, Hive store, user database, or `main` branch was changed.
- Exact-commit Flutter/Dart tests and analyzer remain pending.

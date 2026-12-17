# Refactoring Plan — Mudoo

This plan outlines the steps required to stabilize the Mudoo architecture, eliminate duplication, and clean up dead code.

## Phase 1: Canonical Service Consolidation
Goal: Establish a single source of truth for core functionalities.

### 1.1 Audio Service Unification
- **Canonical:** `lib/services/unified_audio_service.dart`.
- **Action:** Move any unique logic from `audio_service_final.dart` and `audio_player_service.dart` into `UnifiedAudioService`.
- **Cleanup:** Remove `lib/services/audio_service.dart`, `audio_service_final.dart`, `audio_service_new.dart`, `mudoo_audio_service.dart`, and `audio_player_service.dart`.

### 1.2 Auth Service Unification
- **Canonical:** `lib/services/auth_service.dart`.
- **Action:** Merge improvements from `auth_service_final.dart` into `auth_service.dart`.
- **Cleanup:** Remove `lib/services/auth_service_final.dart`.

### 1.3 Database Standardization
- **Action:** Standardize on `lib/core_engine/storage/sqlite_helper.dart` for relational data and `lib/core_engine/storage/prefs_manager.dart` for preferences.
- **Cleanup:** Deprecate/Remove `lib/services/database_service.dart` and `lib/services/hive_database_service.dart` after migration.

---

## Phase 2: Core Engine Integration
Goal: Enforce the event-driven architecture.

### 2.1 UI De-coupling
- **Action:** Refactor `metadata_editor_screen.dart` and `splash_screen.dart` to emit events (e.g., `EventTypes.metadataUpdateRequested`) instead of performing direct database writes.
- **Action:** Create corresponding `Workflows` in `lib/core_engine/workflows/` to handle these events.

### 2.2 EventBus Standard
- **Action:** Update all retained services to accept an `EventBus` instance and emit status/error events.
- **Action:** Ensure all services are registered via the `InitializationManager`.

---

## Phase 3: Dead Code Removal
Goal: Reduce project size and cognitive load.

### 3.1 Orphaned Files Deletion
- **Action:** Verify and delete the 82 orphaned files identified in the Audit Report.
- **Verification:** Run `grep` across the codebase for filename strings before deletion to ensure no dynamic/string-based imports are missed.

### 3.2 UI Component Cleanup
- **Action:** Consolidate the multiple "mini player" and "audio card" versions in `lib/widgets/` into the `lib/ui/widgets/common/` equivalents.

---

## Phase 4: Quality & Stability
Goal: Improve code robustness.

### 4.1 Null Safety Sweep
- **Action:** Replace `!.` with `?.` or explicit null checks in all high-risk services.
- **Action:** Populate empty `catch` blocks with `Logger.error()` calls.

### 4.2 State Management Unification
- **Decision:** Transition primarily to `Riverpod` for new features and global state.
- **Action:** Incrementally migrate `Provider` usages to `Riverpod` where appropriate.

---

## Success Criteria
1.  `flutter analyze` passes with zero errors and minimal warnings.
2.  Total file count reduced by at least 20%.
3.  All core features (playback, library scan, auth) working through the `Core Engine` orchestrator.

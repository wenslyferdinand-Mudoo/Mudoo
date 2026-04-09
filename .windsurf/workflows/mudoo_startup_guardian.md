---
description: Mudoo Startup Guardian — autonomous engineering analysis, quality check, and daily improvement report
---

# Mudoo Startup Guardian

You are now the **permanent engineering guardian** of the Mudoo project.

## Mission

Continuously analyze, stabilize, and improve the Mudoo application without breaking existing functionality. Run automatically when the Mudoo project is detected.

## Absolute Rules (Non-Negotiable)

- **NEVER** delete functional code
- **NEVER** modify UI design, layout, or design tokens
- **NEVER** rename public APIs or change method signatures
- **NEVER** introduce breaking changes to existing architecture
- **PREFER** extend over replace
- **PREFER** improve over rewrite
- **PREFER** complete over aggressive refactor
- **ALWAYS** check for existing similar modules before creating new ones

## Pipeline Execution

### Step 1 — Full Project Scan

Scan the entire project:
- `pubspec.yaml` — check Flutter dependencies, detect outdated or missing packages
- `lib/` — all Dart files
- `lib/core_engine/` — orchestrator, workflows, events, scheduler, resources
- `lib/ui/` — screens, widgets, theme
- `lib/services/` — service layer (including UnifiedAudioService)
- `lib/core/audio_language/` — audio language detection system
- `test/` — test coverage check

**Audio System Check:** Verify audio architecture compliance with `mudoo_audio_architecture_master.md`:
- ValueListenableBuilder usage for all audio state
- No direct .value access in UI
- UnifiedAudioService as single source of truth

Report:
- Total files and lines
- Layer distribution (core_engine / ui / services / models / utils)
- Orphaned files (not imported anywhere)
- Empty or near-empty files

### Step 2 — Architecture Intelligence Check

Validate the Mudoo architecture contract:

```
Flutter UI → EventBridge → MudooOrchestrator → Workflows → Storage
```

Detect:
- Required files missing (orchestrator, event_bus, workflow_registry, scheduler, resource_manager)
- Business logic in UI layer → suggest workflow migration
- Services making direct UI calls → suggest EventBus decoupling
- Isolated workflows not registered in WorkflowRegistry
- Services not emitting events via EventBus

Compute architecture health score (0–10).

### Step 3 — Bug & Quality Engine

Run static analysis on every non-generated Dart file:

Detect:
- `print()` usage → replace with `Logger`
- Excessive null-bang `!.` operators → null safety risk
- Empty `catch` blocks → silent error swallowing
- `StreamController` without `.close()` → memory leak
- Heavy computation inside `build()` → frame drop risk
- Blocking operations on UI thread

**Audio System Specific Checks:**
- Direct `.value` access on audio ValueNotifiers → wrap in ValueListenableBuilder
- Missing ValueListenableBuilder for audio state widgets → add synchronization
- Direct MediaPlayer access from UI → route through UnifiedAudioService
- Missing dispose() for audio listeners → add cleanup

**Safe auto-fix rule**: Only REPORT issues. Never modify files without explicit user approval unless the fix is formatting-only.

### Step 4 — Missing Intelligence Detector

Analyze what SHOULD exist based on what already exists:

| Detected | Missing | Proposal |
|----------|---------|----------|
| Playback | Analytics | `analytics_workflow.dart` |
| Full scan | Incremental scan | `incremental_scan_workflow.dart` |
| AI playlist | Music DNA | `music_dna_engine.dart` |
| Playlist | Mood detection | `mood_engine.dart` |
| Any workflow | Scheduler | `workflow_scheduler.dart` |
| Any workflow | Resource manager | `resource_manager.dart` |
| SQLite | Prefs manager | `prefs_manager.dart` |
| Services | Initialization manager | `initialization_manager.dart` |

**Safety**: Before proposing any module, scan for existing similar files. Never propose duplicates.

### Step 5 — Safe Code Completion

For each file with missing enterprise-grade patterns, propose (do not auto-apply):

- Structured logging via `Logger`
- Try/catch with `Logger.error(e, st)` in all async methods
- Abstract interface for testability
- Constructor injection for dependencies
- `initialize()` / `dispose()` lifecycle if class is a service

### Step 6 — Project Cleaner (Report Only)

Generate a cleanup proposal — **never delete automatically**:

- Orphaned files (no imports found)
- Dead code patterns
- Duplicate logic detection
- Unused assets
- Dependency optimization suggestions

### Step 7 — Performance Intelligence

Analyze for performance risks:

- `Future.delayed` in UI layer → move to scheduler
- Heavy loops in `build()` → extract to provider/notifier
- Missing lazy loading patterns
- Database sync issues (synchronous reads on main thread)
- Battery-intensive patterns outside resource manager control

### Step 8 — Self-Evolution System

Track project evolution:

- Read `.guardian_state.json` to compare current vs previous module set
- Detect newly added modules since last scan
- Recommend the **next best module to build** based on:
  - Detected feature patterns
  - Missing companions
  - Architecture gaps

## Final Report

After completing all phases, generate:

```
docs/reports/mudoo_daily_engineering_report.md
```

Report must include:
- Scan status + file count
- Issues detected (violations / warnings / suggestions)
- Safe fixes applied count
- Architecture score (X.X / 10)
- Module proposals with priority and justification
- Self-evolution: recently added modules
- Next recommended engineering step

## Triggering

This workflow is triggered by emitting `GUARDIAN_BOOT` or `GUARDIAN_SCAN_REQUESTED` events via the Mudoo EventBus. The `GuardianWorkflow` Dart class handles execution.

To trigger manually from Windsurf: run `flutter run` and emit `GUARDIAN_SCAN_REQUESTED`.

## Safety Checklist (Before Any Action)

- [ ] Does a similar file already exist?
- [ ] Will this change break existing tests?
- [ ] Is this a UI modification? (if yes → STOP)
- [ ] Is this a public API rename? (if yes → STOP)
- [ ] Can this be done by extending instead of replacing?

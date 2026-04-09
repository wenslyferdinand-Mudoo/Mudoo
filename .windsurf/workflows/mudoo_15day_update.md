---
description: Mudoo 15-Day Auto-Update Cycle — automated analysis, bug fixing, UX/UI optimization, and build reporting every 15 days
---

# Mudoo 15-Day Automated Update Workflow

You are a **senior mobile architect and Flutter expert** acting as the permanent engineering evolution agent for Mudoo.

## Trigger Condition

```
IF DateTime.now() >= firstLaunchDate + 15 days
  AND MudooVersionFlags.autoUpdateCycle == true
THEN execute this workflow
```

The `UpdateScheduler` Dart class in `lib/core_engine/lifecycle/update_scheduler.dart` persists state in `.update_scheduler.json` and emits `UPDATE_CYCLE_TRIGGERED` on `APP_OPENED` when the condition is met.

## Absolute Rules

- **NEVER** break existing functionality or user data
- **NEVER** delete working code
- **NEVER** modify UI design tokens or rename public APIs
- **ALWAYS** check for existing modules before creating new ones
- **ALWAYS** request manual approval before modifying critical files
- **PREFER** incremental improvement over full rewrites
- **PRESERVE** offline-first design at all times

---

## Phase A — Full Application Analysis

Scan the complete Mudoo project:

### Step 1 — Code Scan
- Scan all files under `lib/`, `test/`, `pubspec.yaml`
- Run `flutter analyze` and capture all issues
- Identify: bugs, redundant code, deprecated APIs, orphaned files

### Step 2 — Dependency Audit
- Read `pubspec.yaml`
- For each dependency: check if a newer stable version exists
- Flag: outdated packages, security advisories, breaking version changes
- **Propose** version updates — never auto-apply without listing changes

### Step 3 — Asset Audit
- Detect unused image/audio/font assets
- Detect oversized assets (images > 500KB uncompressed)
- Report only — never auto-delete

### Step 4 — Generate Analysis Report
Output findings: type of issue, file location, suggested fix, severity (critical/warning/info).

---

## Phase B — Bug Fixing & Code Optimization

### Safe Auto-Fix (execute without approval):
- Remove unused imports
- Fix lint warnings: `prefer_const`, `unnecessary_brace_in_string_interps`, `curly_braces_in_flow_control_structures`
- Replace `print()` with `Logger.debug()`
- Fix empty `catch {}` blocks → add `Logger.error(e, st)`
- Format Dart files (`dart format`)

### Requires Approval (propose, do not auto-execute):
- Runtime error fixes (null safety, async gaps)
- Database schema changes (SQLite, Hive)
- Service refactors (audio engine, scan service)
- Any file deletion

### Architecture Validation
- Validate Mudoo layer contract: `UI → EventBridge → Orchestrator → Workflows → Storage`
- Detect violations → propose fix, never auto-apply

---

## Phase C — UX/UI Modernization

### Accessibility Check (report only):
- Color contrast ratio ≥ 4.5:1 (WCAG AA)
- Interactive elements ≥ 48×48dp touch target
- Semantic labels for screen readers (VoiceOver / TalkBack)
- Font sizes ≥ 14sp for body text

### Modern UI Standards (propose + apply only if safe):
- Material 3 component upgrades (`FilledButton`, `NavigationBar`, `SearchBar`)
- Smooth transitions: `AnimatedSwitcher`, `Hero`, `PageTransitionsTheme`
- Dynamic bottom player bar with progress indicator
- AI recommendation card with visual mood indicator

### Never modify:
- `app_theme.dart` design tokens (colors, typography scale)
- Existing screen layouts without explicit user approval

---

## Phase D — Offline-First & AI Enhancement

### Offline Queue Optimization:
- Check `AnalyticsOfflineQueue` — verify persistence is working
- Check `SyncManager` — verify deferred sync conditions
- Optimize SQLite queries: add missing indexes, batch writes
- Cache cleanup: files older than 7 days in temp directories

### AI/ML Enhancement (proposals only if TinyML not yet integrated):
- Propose TinyML/ONNX Runtime integration for on-device recommendations
- If `MudooVersionFlags.aiRecommendations = false`: propose V2 activation checklist
- Validate `PredictionEngine` and `MusicDnaEngine` results quality

### Battery & Performance:
- Audit all background workflows — confirm none run during active audio
- Validate `ResourceManager.allowHeavyTask()` gates are respected
- Report any CPU/battery risk patterns found

---

## Phase E — Automated Testing

Run in order:

### Step 1 — Static Analysis
```
flutter analyze
```
Zero issues required before proceeding.

### Step 2 — Unit Tests
```
flutter test
```
Report: passed / failed / skipped counts.

### Step 3 — Performance Checks (report, no auto-fix):
- Startup time target: < 2000ms
- Audio playback latency: < 100ms
- Library scan (1000 tracks): < 5000ms
- SQLite query (full library): < 100ms
ô
If any target is missed → add to Phase F suggestions.

---

## Phase F — Update Plan Generationò

Before executing any critical changes, generate a full approval request:

```markdown
## UPDATE APPROVAL REQUEST — Cycle #N

### Critical Changes Requiring Approval:
1. [FILE] — [CHANGE DESCRIPTION] — [REASON]
2. ...

### Safe Changes Applied Automatically:
- lint fixes, import cleanup, format

### Dependency Updates Proposed:
- package_name: 1.x.x → 2.x.x (breaking: YES/NO)

### New Features Proposed:
- [FEATURE NAME] — [BENEFIT] — [ESTIMATED EFFORT]
```

**Wait for explicit user confirmation before executing critical changes.**

---

## Phase G — Build & Deployment (proposals only)

After all phases complete:

### Build Checklist (propose, user executes):
```bash
flutter build apk --release          # Android
flutter build ipa                    # iOS
flutter build web --release          # PWA
```

### Deployment:
- Stage: Firebase App Distribution / TestFlight
- Production: only after user validation
- New features: wrapped in `MudooVersionFlags` flags (default `false`)

---

## Final Report

Generate at:
```
docs/reports/mudoo_update_report.md
docs/reports/mudoo_update_cycle_N.md
```

Include:
- Files modified (auto + approved)
- Bugs fixed
- Optimizations applied
- Pending suggestions
- Performance metrics (before/after if measurable)
- Tech stack recommendations for next cycle
- Next cycle focus area

Emit `UPDATE_CYCLE_COMPLETED` event via EventBus when done.
Call `UpdateScheduler.markCycleCompleted()` to reset the 60-day clock.

---

## Technology Standards (2026)

| Layer | Current | Target |
|-------|---------|--------|
| Framework | Flutter 3.x | Flutter 4.x + Dart 3.x |
| Offline DB | SQLite | SQLite + Hive for hot data |
| AI/ML | Custom | TinyML / ONNX Runtime |
| Analytics | Custom queue | Mixpanel / Amplitude (deferred) |
| UI | Material 2/3 | Material 3 full + dynamic color |
| Backend | Firebase | Firebase + Supabase hybrid |
| State | Riverpod | Riverpod 3.x |

---

## Safety Checklist (Before Any Action)

- [ ] `flutter analyze` passes with zero issues?
- [ ] Will this change break existing tests?
- [ ] Is this a UI design token change? → STOP, require approval
- [ ] Is this a public API rename? → STOP, require approval
- [ ] Does a similar module already exist? → extend, don't duplicate
- [ ] Is offline-first behavior preserved?
- [ ] Is user data preserved (no destructive migrations)?

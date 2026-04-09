---
description: Mudoo Compliance Gate — MANDATORY pre/post check before and after ANY code generation, file creation, or modification. Prevents duplicates, enforces architecture, consults all workflows.
---

# Mudoo Compliance Gate (MCG)

**This workflow is NON-OPTIONAL.** It MUST be consulted BEFORE generating any file, class, module, service, or workflow — and AFTER completing any batch of changes.

---

## ⛔ TRIGGER — When to Execute

This workflow runs:
1. **BEFORE** creating any new file
2. **BEFORE** modifying any existing file
3. **AFTER** completing any task or batch of changes
4. **ON DEMAND** via `/mudoo_compliance_gate`
5. **AT SESSION START** when Mudoo project is detected

---

## PHASE 0 — Workflow Consultation (MANDATORY FIRST STEP)

Before ANY action, read and internalize ALL workflow files:

```
.windsurf/workflows/mudoo_startup_guardian.md
.windsurf/workflows/mudoo_15day_update.md
.windsurf/workflows/review.md
.windsurf/workflows/mudoo_compliance_gate.md (this file)
.windsurf/workflows/mudoo_audio_architecture_master.md (for audio/playback changes)
.windsurf/workflows/mudoo_i18n_gate.md (for ANY text/translation/locale changes)
```

**Audio/Playback Rule:** If modifying audio, playback, or Now Playing UI, MUST also consult `mudoo_audio_architecture_master.md`

**i18n Rule:** If adding/modifying ANY UI text, translation key, locale, or delegate, MUST also consult `mudoo_i18n_gate.md`

Extract and enforce ALL rules from every workflow. Key consolidated rules:

### Absolute Rules (Merged from ALL workflows)

| # | Rule | Source |
|---|------|--------|
| 1 | NEVER break existing functionality or user data | 60-day, Guardian |
| 2 | NEVER delete functional code without explicit approval | 60-day, Guardian |
| 3 | NEVER modify UI design tokens, layouts, or theme | 60-day, Guardian |
| 4 | NEVER rename public APIs or change method signatures | 60-day, Guardian |
| 5 | NEVER introduce breaking changes to existing architecture | Guardian |
| 6 | ALWAYS check for existing modules/files BEFORE creating new ones | 60-day, Guardian |
| 7 | ALWAYS request approval before modifying critical files | 60-day |
| 8 | PREFER extend over replace, improve over rewrite | Guardian |
| 9 | PREFER incremental improvement over full rewrites | 60-day |
| 10 | PRESERVE offline-first design at all times | 60-day |
| 11 | All code must pass `flutter analyze` with ZERO issues | 60-day |
| 12 | Report bugs, security issues, edge cases, null references | Review |
| 13 | NEVER access `.value` directly — use ValueListenableBuilder for audio state | Audio Master |
| 14 | UI must ALWAYS control playback via UnifiedAudioService, never directly | Audio Master |
| 15 | NEVER hardcode UI text strings in Dart — ALL text must use `AppLocalizations.of(context).*` | i18n Gate |
| 16 | NEVER add a translation key to only 1 or 2 languages — ALL 4 maps (en/fr/ht/es) are required | i18n Gate |
| 17 | NEVER use `GlobalMaterialLocalizations.delegate` directly — use `MudooMaterialLocalizationsDelegate()` | i18n Gate |
| 18 | NEVER add `Localizations.override()` in main.dart or any screen — FORBIDDEN, causes ht crash | i18n Gate |
| 19 | NEVER delete existing translation keys without checking all screens for usage | i18n Gate |
| 20 | Source unique des traductions = `lib/localization/app_localizations.dart` — ne jamais créer un 2e fichier maître | i18n Gate |
| 21 | After adding keys: add getter, add to ALL 4 maps, run `flutter analyze` → 0 issues | i18n Gate |

---

## PHASE 1 — Pre-Creation Duplicate Gate

Before creating ANY new file:

### Step 1.1 — Existence Check
```
1. Search by EXACT filename across all of lib/
2. Search by SIMILAR filename (fuzzy: ±2 characters, synonyms)
3. Search by CLASS NAME — does any class with this name already exist?
4. Search by FUNCTIONALITY — does a module doing the same thing exist?
```

### Step 1.2 — Decision Matrix

| Condition | Action |
|-----------|--------|
| Exact file exists at target path | STOP. Edit existing file instead. |
| Similar file exists elsewhere | STOP. Evaluate which is better. Extend the better one. |
| Same class name exists | STOP. Rename or merge. |
| Same functionality exists in different module | STOP. Extend existing, do NOT create duplicate. |
| No match found | PROCEED with creation. |

### Step 1.3 — Duplicate Resolution
If duplicates are found:
1. Compare both files line-by-line
2. Score each: completeness, correctness, architecture compliance, test coverage
3. **KEEP** the higher-scored file
4. **MERGE** any unique useful code from the lower-scored file into the keeper
5. **DELETE** the lower-scored file permanently
6. Update ALL imports/exports referencing the deleted file
7. Run `flutter analyze` to verify zero breakage

---

## PHASE 2 — Architecture Contract Validation

Every file must respect the Mudoo layer architecture:

```
Flutter UI → EventBridge → MudooOrchestrator → Workflows → Storage
```

### Layer Rules:

| Layer | Directory | Can Import | CANNOT Import |
|-------|-----------|------------|---------------|
| UI | `lib/ui/` | services, models, localization | core_engine (directly) |
| Services | `lib/services/`, `lib/core/services/` | models, core_engine | ui |
| Core Engine | `lib/core_engine/` | utils, storage, models | ui, services |
| Features | `lib/features/` | core_engine/storage, utils, models | ui, services |
| Models | `lib/models/` | (none — pure data) | everything |
| Utils | `lib/utils/` | (none — pure utilities) | everything |

### File Naming Convention:
- Services: `*_service.dart`
- Engines: `*_engine.dart`
- Models: `*_model.dart` or descriptive noun
- Repositories: `*_repository.dart`
- Workflows: `*_workflow.dart`
- Screens: `*_screen.dart`
- Widgets: `*_widget.dart` or descriptive noun

### Required Patterns in Every Service/Engine:
- Structured logging via `Logger` (NOT `print()`)
- `try/catch` with `Logger.error(e, st)` in all async methods
- `initialize()` / `dispose()` lifecycle if stateful
- Constructor injection for dependencies

---

## PHASE 3 — Post-Completion Verification

After ANY batch of changes:

### Step 3.1 — Re-read all workflows
Re-read ALL `.windsurf/workflows/*.md` files. Verify every rule was respected.

### Step 3.2 — Static Analysis
```
flutter analyze
```
MUST return **zero issues**. If not, fix ALL issues before proceeding.

### Step 3.3 — Duplicate Sweep
Scan the entire `lib/` tree for:
- Files with identical or near-identical names
- Classes with the same name in different files
- Modules providing the same functionality
- Re-export files that are now orphaned

Resolution: merge → keep best → delete duplicates → update imports.

### Step 3.4 — Import Integrity Check
- Every file in the features barrel (`lib/features/features.dart`) must exist on disk
- Every export in `lib/core_engine/core_engine.dart` must exist on disk
- No circular imports
- No orphaned exports (exporting a file that doesn't import anything useful)

### Step 3.5 — Offline-First Verification
- No feature depends on network connectivity for core functionality
- All network-dependent features have an offline fallback or queue
- User data is NEVER lost if network is unavailable

---

## PHASE 4 — Ultra-Complete Report

Generate a comprehensive report after every execution:

```markdown
# Mudoo Compliance Gate Report — [DATE]

## 1. Workflows Consulted
- [ ] mudoo_startup_guardian.md
- [ ] mudoo_15day_update.md
- [ ] review.md
- [ ] mudoo_compliance_gate.md

## 2. Pre-Creation Gate
- Files checked for duplicates: N
- Duplicates found: N
- Duplicates resolved: N (kept: X, deleted: Y)

## 3. Files Created / Modified
| File | Action | Reason |
|------|--------|--------|
| path | created/modified/deleted | why |

## 4. Architecture Compliance
- Layer violations found: N
- Layer violations fixed: N
- Architecture score: X/10

## 5. Static Analysis
- `flutter analyze`: PASS/FAIL (N issues)
- Issues fixed: N
- Remaining: N

## 6. Duplicate Audit
| File A | File B | Resolution |
|--------|--------|------------|
| path   | path   | kept A / merged / deleted B |

## 7. Rule Compliance Matrix
| Rule # | Rule | Status |
|--------|------|--------|
| 1 | Never break existing | ✅/❌ |
| 2 | Never delete functional code | ✅/❌ |
| ... | ... | ... |

## 8. Offline-First Check
- All features work offline: ✅/❌
- Network-dependent features with fallback: N/N

## 9. Recommendations
- [suggestion 1]
- [suggestion 2]
```

---

## PHASE 5 — CSpell Dictionary Maintenance

When cspell reports unknown words (especially French words in comments), follow this protocol:

### Step 5.1 — Identify False Positives
```
1. Check if the word is a French word in a comment/documentation
2. Check if the word is a technical term specific to Mudoo
3. Check if the word is a proper noun (name, brand, etc.)
```

### Step 5.2 — Add to Mudoo Dictionary
**File**: `.mudoo_dictionary.json`

```json
{
  "allowedWords": [
    "existingWord",
    "NEW_FRENCH_WORD"  // Add here
  ],
  "wordCount": N+1,
  "lastUpdated": "2026-04-09T00:00:00.000Z"
}
```

**Common French Words to Add**:
- Comment terms: `dynamiquement`, `façon`, `sécurisée`, `facilement`
- UI terms: `adaptative`, `adaptatif`, `adaptatives`, `secondaire`
- Feature terms: `atténuée`, `transparence`, `Décorations`, `légères`
- Action terms: `Vérifie`, `titres`, `élevée`, `crire`, `attente`

### Step 5.3 — Update Word Count
Always update `wordCount` to match the total number of words in `allowedWords` array.

### Step 5.4 — Verification
```bash
cspell lint "**/*.dart" --config cspell.json
```

---

## PHASE 6 — Recent Modifications Log

Track all major changes to reinforce workflow precision:

### 2026-04-09 — i18n Architecture Fix + Kreyòl Enrichissement
| File | Change | Impact |
|------|--------|--------|
| `material_locale_fallback.dart` | +MudooMaterialLocalizationsDelegate +MuduoCupertinoLocalizationsDelegate | Supprime crash ht |
| `app_localizations.dart` | Delegates mis à jour (Mudoo delegates) | Plus de GlobalMaterial direct |
| `main.dart` | Suppression Localizations.override + materialLocale | Architecture propre |
| `app_localizations.dart` | +17 clés v2.1 (EN/FR/HT/ES) | Enrichissement UI |
| `app_localizations.dart` | +11 clés v2.2 audio settings (EN/FR/HT/ES) | Paramètres audio localisés |
| `app_localizations.dart` | +2 clés manquantes fr (songsPlayed, totalTime) | Parité fr complète |
| `app_localizations.dart` | Correction 6 valeurs ht (topPlayed, yourMusicUniverse, languageFrench, etc.) | Orthographe Kreyòl |
| `home_screen.dart` | 14 strings hardcodées remplacées par AppLocalizations | Zéro hardcode |

### 2026-04-09 — Haitian Creole Localization Complete
| File | Change | Impact |
|------|--------|--------|
| `app_localizations.dart` | +19 new keys (EN/FR/HT/ES) | Full Creole support |
| `equalizer_screen.dart` | Localized title, effects, knobs | Main EQ in Creole |
| `equalizer_tab.dart` | Localized header, tooltips | Secondary EQ in Creole |
| `profile_screen.dart` | Localized 4 tabs + 2 headers | Profile in Creole |
| `home_screen.dart` | Localized tooltip | Home EQ button in Creole |

### 2026-04-09 — Equalizer Unification Complete
| File | Change | Impact |
|------|--------|--------|
| `equalizer_widgets.dart` | Created shared widgets | Code deduplication |
| `equalizer_screen.dart` | Refactored to use shared widgets | Main Equalizer |
| `equalizer_tab.dart` | Refactored with compact design | Secondary Equalizer |

### 2026-04-09 — Dictionary Update
| File | Change | Words Added |
|------|--------|-------------|
| `.mudoo_dictionary.json` | +18 French words | 32 → 50 words |

---

## QUICK REFERENCE — Before Creating Any File

```
1. READ all workflows (including mudoo_i18n_gate.md)
2. SEARCH for existing similar file
3. SEARCH for existing similar class
4. SEARCH for existing similar functionality
5. Check cspell dictionary if adding French/Creole terms
6. If found → EXTEND or MERGE, never duplicate
7. If not found → CREATE
8. NO hardcoded text → ALL strings via AppLocalizations
9. After creation → flutter analyze
10. After batch → FULL compliance check
11. GENERATE report
```

---

## Emergency Override

If a workflow rule conflicts with user's explicit request:
1. State the conflict clearly
2. Cite the specific rule being violated
3. Propose the compliant alternative
4. Execute ONLY if user explicitly confirms override

---

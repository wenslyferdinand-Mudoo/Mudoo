# Mudoo — Intelligent Private Music Player

A high-fidelity, privacy-first Flutter music player with on-device AI (Gemma), Haitian Creole localization, and a production-grade multi-agent development architecture.

---

## Getting Started

### Prerequisites

- Flutter `>=3.41.0 <4.0.0`
- Java 17
- Android SDK 34+
- Firebase project configured (see `FIREBASE_SETUP.md`)

### Clone & Setup

```bash
git clone https://github.com/wenslyferdinand-Mudoo/Mudoo.git
cd Mudoo

# Install Git hooks (run once per clone — required)
git config core.hooksPath .githooks

# Install dependencies
flutter pub get

# Verify project health
flutter analyze --no-fatal-infos
```

> **Note:** The `git config core.hooksPath .githooks` command activates the pre-commit guard that blocks accidental commits of agent artifacts (`.agents/`, `.devin/skills/`), gitlinks, and sensitive files. This is required for all contributors and AI agents.

### Android Signing

Copy the signing template and fill in your values:

```bash
cp android/key.properties.example android/key.properties
# Edit android/key.properties with your keystore credentials
# NEVER commit key.properties — it is gitignored
```

---

## Architecture

- **Audio Engine** — `UnifiedAudioService` (singleton SSOT, `BaseAudioHandler`, MediaSession)
- **AI** — On-device Gemma via MediaPipe (`GemmaInferenceService`)
- **State** — Riverpod + `ValueListenableBuilder` (no direct `.value` in `build()`)
- **Storage** — SQLite (sqflite) with versioned migrations
- **i18n** — 4 languages: Haitian Creole (ht), French (fr), English (en), Spanish (es)

See `ARCHITECTURE_AUDIT_REPORT.md` and `docs/architecture/` for full documentation.

---

## CI/CD

| Workflow | Trigger | Purpose |
|---|---|---|
| `qa_pipeline.yml` | Push to main/develop | Analyze → Build → Maestro → Distribute |
| `release.yml` | Push tag `v*` | Build APK → GitHub Release → Firebase Hosting |
| `repo_guard.yml` | Every PR + push | Block agent artifacts, gitlinks, sensitive files |
| `pr_intelligence.yml` | Every PR | Analyze + classify + smart comment (non-blocking) |

---

## Security

- `android/key.properties` — gitignored, never committed
- `.agents/` and `.devin/skills/` — gitignored and blocked at commit + CI level
- See `.jules/sentinel.md` for the AI agent security contract
- See `.github/CODEOWNERS` for required code review ownership

---

## Flutter Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

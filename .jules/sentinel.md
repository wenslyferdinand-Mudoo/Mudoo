## AGENT SECURITY CONTRACT — READ BEFORE ANY ACTION
**Scope:** These rules apply to Jules and any automated agent operating on this repository.

### Authorized directories (may be created/modified)
- `lib/` — Flutter/Dart source code
- `test/` — Flutter tests
- `android/` — Android native code
- `ios/` — iOS native code
- `assets/` — App assets (images, fonts, audio)
- `docs/` — Project documentation
- `tools/workflows/` — Mudoo DevOps scripts
- `.github/` — GitHub Actions and templates
- `.jules/` — Jules AI configuration only
- `.windsurf/workflows/` — Windsurf IDE workflows only
- `.devin/workflows/` — Devin workflows only
- `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`
- `README.md`, `RULES.md`, top-level config files

### FORBIDDEN — Never create, commit, or stage these
- `.agents/` or `.agents/**` — Windsurf Firebase skill packs (IDE-internal only)
- `.devin/skills/` — Any skills directory injected by Devin
- `.devin/memory/` — Devin runtime memory
- `skills/` or `**/skills/` at any depth
- `cyber-security/` or any `*-security/` directory
- Any directory from external repositories (e.g. `Anthropic-Cybersecurity-Skills/`)
- `signing_report.txt`, `analyze_*.txt`, `tatus`, `build_errors.txt` — generated garbage
- `android/key.properties` — contains real credentials, NEVER commit

### On startup, Jules MUST verify
1. Run `git ls-tree -r HEAD | grep "^160000"` → must return empty (no gitlinks)
2. Run `git ls-files | grep -E "\.agents/|\.devin/skills/"` → must return empty
3. Only modify files inside the authorized directories listed above
4. Never `git submodule add` anything
5. Never stage files matching patterns in `.gitignore`

---

## 2025-05-14 - [Path Traversal in ArtworkRepository]
**Vulnerability:** The `ArtworkRepository` allowed arbitrary file deletion and potential arbitrary file writes via path traversal in `deleteArtwork` and `saveArtwork` because paths were not validated against the designated storage directory.
**Learning:** File management repositories that accept paths or extensions as parameters must explicitly verify that the resulting file operations are restricted to the intended sandbox directory.
**Prevention:** Always use `path.isWithin` to validate paths before deletion and sanitize/whitelist extensions before file creation.

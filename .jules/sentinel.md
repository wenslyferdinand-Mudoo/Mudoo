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

## 2025-05-18 - [Insecure XOR Cipher and Hardcoded Key in LocalShareService]
**Vulnerability:** `LocalShareService` utilized a static hardcoded key (`mudoo_share_key_2024`) with symmetric XOR encryption for .mudoo file exports/imports. This made shared files highly vulnerable to known-plaintext attacks and reverse engineering, compromising user metadata confidentiality.
**Learning:** Home-grown or basic XOR encryption provides no actual cryptographic security or authenticated integrity. Sensitive user-controlled file exports should always employ industry-standard authenticated encryption.
**Prevention:** Use AES-256-GCM with cryptographically secure random IVs (which are prepended to the ciphertext) and derive encryption keys from secure environment variables (`String.fromEnvironment`), while keeping a fallback legacy decoder for backwards compatibility.

## 2025-05-16 - [Insecure Key Derivation in AesGcmEncryptor]
**Vulnerability:** Initial implementation of AES-256-GCM key derivation used `String.substring(0, 32)` and `padRight(32)`, which is unsafe in Dart because it operates on UTF-16 code units rather than bytes. This could lead to runtime crashes or truncated keys if the input string contains multi-byte characters.
**Learning:** Cryptographic keys must always be derived based on byte length, not string length. Padding with spaces is also a weak strategy compared to hashing.
**Prevention:** Always use a robust hashing algorithm like SHA-256 to derive a fixed-length byte array from a string input before using it as a cryptographic key.

## 2025-05-14 - [Path Traversal in ArtworkRepository]
**Vulnerability:** The `ArtworkRepository` allowed arbitrary file deletion and potential arbitrary file writes via path traversal in `deleteArtwork` and `saveArtwork` because paths were not validated against the designated storage directory.
**Learning:** File management repositories that accept paths or extensions as parameters must explicitly verify that the resulting file operations are restricted to the intended sandbox directory.
**Prevention:** Always use `path.isWithin` to validate paths before deletion and sanitize/whitelist extensions before file creation.

## 2024-05-23 - [Path Traversal in EnrichmentApplierService]
**Vulnerability:** The `EnrichmentApplierService.downloadCover` method used `trackId` directly in a file path, allowing potential arbitrary file writes via path traversal if `trackId` was manipulated to include directory separators.
**Learning:** Even backend-to-backend services that receive identifiers (like `trackId`) from external sources or other modules must treat these identifiers as untrusted when using them in file system operations.
**Prevention:** Sanitize all identifiers used in file paths by removing or replacing directory separators and validate the final destination path using `path.isWithin`.

## 2025-05-15 - [SQL Injection in LyricsRepository]
**Vulnerability:** `LyricsRepository.save` used string interpolation to insert `songId` into a raw SQL query via `SQLiteHelper.execute`. This was primarily caused by the `SQLiteHelper.execute` wrapper lacking support for parameterized queries.
**Learning:** Database wrapper methods like `execute` must always support parameterization to discourage developers from using unsafe string interpolation for raw SQL.
**Prevention:** Ensure all database helper methods (insert, query, update, delete, execute) accept arguments for parameterization and use them consistently.

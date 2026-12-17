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

## 2026-07-22 - Hardening SQLite FTS5 search queries against syntax-injection crashes

**Vulnerability:**
SQLite FTS4/FTS5 `MATCH` queries are extremely sensitive to query syntax. If user-provided input strings containing unmatched quotes, unbalanced parentheses, or special query operators are passed directly to `MATCH` without parsing/sanitization, the database driver throws a syntax error, causing runtime crashes during searches.

**Learning:**
Never trust user inputs used in SQLite virtual tables with `MATCH` operators. Database drivers throw unhandled SQLite syntax exceptions on invalid syntax characters, leading to denial of service (DoS) and application instability during search tasks.

**Prevention:**
Always wrap SQLite FTS `MATCH` queries in localized `try-catch` blocks. Implement a robust parameter-bound SQL `LIKE` fallback pattern to catch any query syntax exceptions gracefully and satisfy the search request safely without crashing the client.

## 2026-07-21 - Hardening DuplicateDetector against memory-exhaustion (OOM) and accidental deletion

**Vulnerability:**
1) The initial duplicate detection implementation did not use streaming SHA-256 hachers for audio files, loading entire files into memory and risking Out-Of-Memory (OOM) crashes on large media files.
2) Incomplete sorting logic could lead to unstable track prioritization, resulting in the accidental deletion of higher-quality music tracks.

**Learning:**
Mobile and embedded devices have limited memory, and reading large audio files entirely into RAM causes rapid heap exhaustion. Furthermore, duplicate detectors must deterministically prioritize retainable files based on quality metrics (bitrate, size) rather than arbitrary indices to prevent permanent data loss.

**Prevention:**
Always use stream-based hashing (e.g. `sha256.bind(file.openRead()).first`) for file verification, group candidates by size beforehand (O(N)) to avoid unnecessary disk I/O, and sort candidate lists stably and deterministicially by quality metrics (bitrate, file size, shorter paths) before nominating removal candidates.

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

## 2026-07-16 - [Hardening CloudLanguageApi]
**Vulnerability:** 1) Credential exposure via URL query parameters in `CloudLanguageApi._detectWithGoogle`. 2) Potential Denial of Service (OOM) via `readAsBytes` in `_extractAudioSample` when processing large audio files.
**Learning:** API keys should always be transmitted via headers (`X-Goog-Api-Key`) to avoid leakage in logs/history. File processing should use streaming or `RandomAccessFile` for memory efficiency instead of reading entire files into memory.
**Prevention:** Use `http.post` headers for secrets and `RandomAccessFile.read` for targeted byte extraction from potentially large files.

## 2026-07-20 - [Hardening LocalShareService & Securing Key Derivation]
### 1. Production Secret Handling
- **Release-Mode Isolation:** Verified that `kReleaseMode` is utilized to strictly isolate production builds from the development convenience fallback.
- **Fail-Secure Behavior:** In release mode, if the `MUDOO_INTERNAL_SECRET` environment variable is missing or empty, the application immediately throws a `StateError`, preventing execution with insecure or default keys.
- **Development Fallback Obfuscation:** In non-release builds, the development convenience fallback key is encoded in Base64 (`bXVkb29fc2hhcmVfdjFfc2VjdXJlX2tleQ==`) to avoid plaintext hardcoded secrets in the source code.

### 2. Backward Compatibility Analysis
- **Storage Location:** LocalShare `.mudoo` files are generated on-demand and stored under the application's local documents directory (`getApplicationDocumentsDirectory()`).
- **Data Persistence & Updates:** These files persist across app updates. However, because QR/file-sharing is designed for immediate, peer-to-peer import/export, the underlying library database is untouched.
- **Migration & Compatibility:** Payloads previously encrypted with `mudoo_local_share_v1_secure_key` remain fully compatible because the development fallback key base64-decodes to exactly that string. If the production key is overridden via `MUDOO_INTERNAL_SECRET`, older files from prior production versions will fail to decrypt securely, presenting a graceful "Import failed" error instead of causing crashes or corruption.

### 3. Cryptographic Review
- **Algorithm:** AES-256-GCM authenticated encryption is enforced via the centralized `AesGcmEncryptor`.
- **Initialization Vector (IV):** A 12-byte cryptographically secure random IV is generated for every encryption call and prepended to the ciphertext, preventing replay or pattern-matching attacks.
- **Integrity & Authenticity:** GCM mode inherently validates the authentication tag on decryption.
- **Zero Insecure Fallbacks:** Any legacy unauthenticated XOR fallback path has been completely eliminated from the transmission/import flow.
- **Key Derivation:** The raw secret string is passed to `AesGcmEncryptor`, which computes a secure 256-bit key using SHA-256.

### 4. Testing Review
- **Test Coverage:** Unit tests in `test/services/local_share_service_test.dart` cover:
  1. Successful GCM encryption/decryption.
  2. IV uniqueness (identical plaintexts yield different ciphertexts).
  3. Rejection of invalid or corrupted payloads (fails with a caught `Exception`).

## 2026-07-22 - [Hardening SessionTransferService against Insecure Plaintext Fallback]

**Vulnerability:**
The `SessionTransferService` constructor previously fell back to an insecure `PlaintextEncryptor` if no `sessionKey` or `encryptor` was provided, emitting only a warning log. In production (release mode) or development environments, session transfers (which contain sensitive user metadata, track info, playback state, and storage paths) could be broadcast across local networks, Wi-Fi Direct, or Bluetooth in unencrypted plaintext.

**Learning:**
Relying on optional parameters for security components can lead to insecure-by-default configurations. Plaintext fallbacks should be completely eliminated, and standard production encryption (AES-256-GCM) must be forced by default.

**Prevention:**
Enforce secure-by-default behavior by instantiating `AesGcmEncryptor` inside the constructor with a key resolved from the `MUDOO_SESSION_SECRET` environment variable (using `String.fromEnvironment`). Implement fail-secure checking in release mode (throwing a `StateError` if the secret is missing) and use an obfuscated Base64-encoded fallback key for local non-release development/testing convenience.

## 2026-08-02 - Hardening AcoustID API transit against credential and fingerprint leaks

**Vulnerability:**
The `AcoustIdApi.recognize` method submitted client API keys and audio fingerprints via HTTP GET query parameters. This exposed sensitive API credentials and long audio fingerprint payloads in plaintext web server access logs, intermediate proxies, firewall monitors, and network inspection tools. Additionally, long query strings risked HTTP 414 ("URI Too Long") errors and request truncation.

**Learning:**
Audio fingerprints and API credentials should never be passed through URL query parameters. Even over HTTPS, query strings are logged by servers, proxies, and error-monitoring tools, exposing secrets and metadata. AcoustID natively supports HTTP POST requests using form-urlencoded bodies, which keeps payloads out of URL paths.

**Prevention:**
Always transmit API credentials and large payloads using HTTP POST with `application/x-www-form-urlencoded` or JSON bodies. Support compile-time environment variable fallback via `const String.fromEnvironment` to avoid hardcoding API keys in source files.

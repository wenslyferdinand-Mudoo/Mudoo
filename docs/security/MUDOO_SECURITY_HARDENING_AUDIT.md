# Mudoo — Security Hardening Audit

**Status:** Baseline assessment in progress  
**Target:** Android-first, offline-first Flutter application  
**Branch:** `security/mudoo-hardening-audit`  
**Baseline commit:** `844487ef8e9de981b1d03a7ab37f37fb329ec25a`  
**Policy:** No changes to `main`, no production Firebase changes, no data migration, no credential revocation, and no release until evidence and explicit approval.

## 1. Product-specific threat model

Mudoo is primarily a private, local music player. Its core assets are local audio files, SQLite databases, Hive/preferences data, encryption keys used by local sharing, Firebase identity/cloud metadata where enabled, signing credentials, and any future online enrichment endpoints.

This is not a conventional web application. Controls must be mapped to the actual attack surface:

- Browser-only controls (CORS, browser cookies, CSRF tokens, CSP and web XSS mitigations) are not blanket requirements for the native Flutter application. They become relevant only to an actual web client, WebView, or server-side web endpoint.
- Mudoo's local SQLite database is not a remotely exposed database server. Focus on parameter binding, schema/migration integrity, app sandboxing, encryption of sensitive local data, and safe file-path handling.
- Firebase client configuration values such as the Firebase API key identify a project; they are not equivalent to service-account private keys. Never ship service-account JSON, Admin SDK credentials, private signing keys, or privileged server tokens in the app.
- Firebase Authentication can provide identity if account/cloud features are enabled. It does not by itself authorize access to each user's Firestore/Storage records; server-side Firebase Security Rules and App Check are required for those resources.
- Mudoo's core playback is offline. Network restrictions must not break local playback, scanning, playlists, or existing offline data.
- No payment processing, public admin console, password-reset web flow, or general user-upload backend has been established by the inspected baseline. Those controls are conditional, not features to invent.

## 2. Verified baseline observations

| Area | Evidence | Initial assessment |
|---|---|---|
| Android cleartext traffic | `android/app/src/main/AndroidManifest.xml` sets `android:usesCleartextTraffic="false"` | Positive baseline; verify all network clients and platform configs. |
| Firebase client SDKs | `pubspec.yaml` includes Firebase Core, Auth, Firestore, Analytics and Remote Config | Cloud attack surface exists in dependencies; actual initialization and data access paths still need full tracing. |
| Firebase Security Rules | No root `firestore.rules` or `storage.rules` file was found at the inspected paths; `firebase.json` does not declare Firestore/Storage rules | Rules may be managed outside this repository. Must inspect Firebase Console/deployed rules before claiming database protection. |
| Local secrets exclusions | `.gitignore` excludes `.env*`, `android/key.properties`, keystores and common signing files | Positive prevention, but ignore rules do not prove secrets were never committed or exposed in history. |
| Static hosting headers | `firebase.json` sets `Access-Control-Allow-Origin: *` on `/mudoo-version.json` | Review necessity and narrow if cross-origin consumers are not required. This is a static metadata file, not proof of a permissive API. |
| SQL injection | Repository guidance in `.jules/sentinel.md` records a prior interpolated SQL issue in LyricsRepository and mandates parameter binding | Historical risk is documented; every current DAO/raw SQL call still requires code-level audit and tests. |
| FTS search | Repository guidance records FTS syntax-injection/crash risk and recommends safe fallback handling | Audit all current MATCH call sites and ensure user input cannot crash search or cause expensive scans. |
| App authentication | Firebase Auth SDK is present; the inspected `main.dart` excerpt delegates initialization to `InitializationManager` | Authentication provider configuration, enforcement, account lifecycle and authorization are not yet verified. |
| Dependency health | `pubspec.yaml` pins version ranges; no current advisory scan was executed in this baseline | Run `flutter pub outdated`, `dart pub audit` where supported, and OSV/Dependabot review in CI before updating packages. |

## 3. Required hardening work

### P0 — Identity, cloud authorization, and secrets
1. Trace Firebase initialization and every Auth/Firestore/Remote Config/Analytics call.
2. Verify Firebase Auth providers, email enumeration protections, account recovery settings, MFA policy where appropriate, and token lifecycle.
3. Verify deployed Firestore and Storage rules are default-deny, owner-scoped, validate field types/ranges, and prevent privilege escalation. Add rules files to source control only after confirming the live rules and intended schema.
4. Enable and enforce Firebase App Check for supported production resources, initially in monitoring mode and then enforcement after telemetry confirms legitimate clients.
5. Search current files and complete Git history for credentials. Treat any confirmed privileged credential as compromised: rotate/revoke through its issuing provider, never by editing repository text alone.
6. Keep privileged credentials server-side; use Android Keystore / platform secure storage for device-held secrets where appropriate. Do not treat obfuscation or Dart defines as secret storage.

### P0 — Local data and file-system boundary
1. Audit all SQLite DAO methods, rawQuery/rawUpdate/execute, FTS MATCH expressions and dynamic identifiers. Bind all values; whitelist identifiers that cannot be bound.
2. Preserve the approved SQLite SSOT migration constraints: no database filename switch, schema migration, runtime routing change, or production data mutation as part of this security work without separate evidence and approval.
3. Audit path traversal in artwork, lyrics, downloads, import/export and sharing flows. Canonicalize paths and constrain writes/deletes to app-owned directories.
4. Audit local share AES-GCM key derivation, nonce uniqueness, key lifetime and secure key storage. Do not weaken the existing encryption implementation.
5. Do not log email addresses, tokens, local paths, listening history, or secret material. Add privacy-safe security events for repeated auth failures, integrity failures and suspicious remote responses.

### P1 — Network, transport, and API boundaries
1. Keep Android cleartext traffic disabled. Audit every URL, redirect, Dio/http client, certificate validation path, and platform network security configuration.
2. Reject non-HTTPS production endpoints. Do not add certificate pinning without a rotation strategy and test coverage.
3. Add bounded timeouts, response-size limits, retry budgets and endpoint-specific throttling for online enrichment/sync services.
4. Validate remote JSON and all user-controlled data at the boundary; never trust client-supplied prices, entitlements or payment status if commerce is introduced.
5. Restrict CORS, CSRF, cookies, CSP and browser security headers only in a real web/API surface where those controls apply. Do not add irrelevant web middleware to the offline mobile client.

### P1 — Platform and release integrity
1. Review Android exported components, intent filters, backup/data extraction policy, permissions, deep links and WebView usage.
2. Confirm release builds disable debug banners/logging and do not expose diagnostic endpoints or verbose sensitive logs.
3. Keep signing keys and CI credentials outside source control; use least-privilege GitHub Actions permissions and protected release environments.
4. Add dependency/advisory scanning and secret scanning to CI. Pin third-party GitHub Actions to immutable commit SHAs where practical.
5. Remove dependencies only after a verified usage and transitive-dependency analysis; do not perform broad package cleanup during security remediation.

## 4. Validation gates

- Static analysis: `flutter analyze --no-fatal-infos`
- Unit/regression tests for auth boundaries, SQLite parameter binding, FTS malformed input, path traversal, AES-GCM and file-size limits.
- Android release build and manifest inspection.
- Dependency/advisory scan against the lockfile.
- Secret scan of current tree and full Git history; report findings by file/commit without reproducing secret values.
- Firebase Emulator Suite tests for Auth/Firestore/Storage rules, followed by read-only inspection of deployed rules.
- Negative tests: unauthenticated access, cross-user reads/writes, malformed payloads, oversized files, invalid URLs, repeated requests, expired/replayed tokens.
- Full regression suite must pass on the exact candidate SHA before any merge or release.

## 5. Explicitly not done in this baseline

No application source code has been changed. No Firebase Console configuration or deployed rules have been changed. No credentials have been revoked or rotated. No package has been upgraded or removed. No production build has been released. No full Git-history secret scan, dependency advisory scan, Firebase rules test, or Flutter test suite has been executed in this audit step.

## 6. Current status

**Baseline only — not a security certification.** The evidence above is limited to the files successfully inspected. The next implementation step is to trace Firebase initialization/data access and inspect the complete SQLite/file/network call sites, then add tests before changing behavior.

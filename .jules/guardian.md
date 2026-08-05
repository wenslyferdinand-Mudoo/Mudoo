# MUDOO PRIVACY JOURNAL — PRIVACY GUARDIAN 🔒
**Scope:** Critical privacy learnings and architectural protections implemented in Mudoo.

## 2026-04-10 - [Telemetry Opt-In & Privacy by Default]
**Privacy Risk:** Firebase Analytics was initialized with collection enabled by default (`_enabled = true` and `setAnalyticsCollectionEnabled(true)`), which automatically transmitted usage and playback patterns to third-party Firebase/Google servers upon startup. This violated the "Privacy by Default" principle where no private user data should be transmitted without explicit consent.
**Learning:** Third-party analytics and crash reporting SDKs must be disabled by default. Telemetry should be entirely optional, and the first-run experience must respect user data ownership by requiring an explicit opt-in.
**Prevention:**
1. Initialize telemetry collection with a default value of `false`.
2. Load consent status dynamically from encrypted/secure local storage or standard local preferences (`SharedPreferences`).
3. Provide a clear, transparent settings UI control that informs users of the diagnostic purpose and allows them to toggle telemetry and revoke/grant consent easily.

## 2026-04-11 - [Deception-Free Consent & Deletion Enforcement]
**Privacy Risk:** Mudoo's Settings screen provided an "Historique d'écoute" toggle, but the persistence services (`PlayHistoryService` and `MudooDatabase`) completely ignored this setting and silently logged user playback activity anyway. Additionally, user data deletion buttons ("Supprimer l'historique" and "Vider le cache") were dummy mock handlers that only showed snackbars without deleting any database records or files on disk, representing a severe deception of the user's explicit deletion intent.
**Learning:** Toggles and controls in the Privacy UI must be directly bound to underlying services. Background recording, database logs, and caches must strictly respect consent state. Deletion actions must be deception-free and perform real, irreversible purging of local records and files.
**Prevention:**
1. Check SharedPreferences user-consent toggles (e.g., `s_history`) directly in backend logger and persistence methods before writing any data.
2. Ensure deletion routines actually call SQLite truncate/delete and file system deletion APIs (`Directory.delete(recursive: true)`), then recreate empty parent directories if necessary to avoid file lock or write issues.
3. Unit test both consent enforcement (no tracking on opt-out) and deletion persistence.

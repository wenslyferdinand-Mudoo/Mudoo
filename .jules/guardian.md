# MUDOO PRIVACY JOURNAL — PRIVACY GUARDIAN 🔒
**Scope:** Critical privacy learnings and architectural protections implemented in Mudoo.

## 2026-04-10 - [Telemetry Opt-In & Privacy by Default]
**Privacy Risk:** Firebase Analytics was initialized with collection enabled by default (`_enabled = true` and `setAnalyticsCollectionEnabled(true)`), which automatically transmitted usage and playback patterns to third-party Firebase/Google servers upon startup. This violated the "Privacy by Default" principle where no private user data should be transmitted without explicit consent.
**Learning:** Third-party analytics and crash reporting SDKs must be disabled by default. Telemetry should be entirely optional, and the first-run experience must respect user data ownership by requiring an explicit opt-in.
**Prevention:**
1. Initialize telemetry collection with a default value of `false`.
2. Load consent status dynamically from encrypted/secure local storage or standard local preferences (`SharedPreferences`).
3. Provide a clear, transparent settings UI control that informs users of the diagnostic purpose and allows them to toggle telemetry and revoke/grant consent easily.

## 2026-04-11 - [Deception-Free User Data Deletion & Privacy Controls]
**Privacy Risk:** Providing settings options like 'Supprimer l'historique' (Delete history) or 'Vider le cache' (Clear cache) that act as placeholders/dummy elements (only showing a toast without actual backend action) deceives users and violates the principle of "Users should always be able to delete their data." This damages user trust and constitutes a privacy control leak.
**Learning:** Privacy settings must never be deceptive. Any user request to delete their data must trigger synchronous or asynchronous back-end purges that fully delete database tables, cache files, and reset playback metrics.
**Prevention:**
1. Back settings toggles/actions with actual functional database queries (e.g., clearing listening history and reset track metrics).
2. Cleanly and securely purge the designated cache directory (`mudoo_art`) and the system's temporary directory when requested.
3. Test these methods via mocked environments to guarantee they function without causing regressions or app crashes.

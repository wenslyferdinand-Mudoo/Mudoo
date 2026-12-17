# MUDOO PRIVACY JOURNAL — PRIVACY GUARDIAN 🔒
**Scope:** Critical privacy learnings and architectural protections implemented in Mudoo.

## 2026-04-10 - [Telemetry Opt-In & Privacy by Default]
**Privacy Risk:** Firebase Analytics was initialized with collection enabled by default (`_enabled = true` and `setAnalyticsCollectionEnabled(true)`), which automatically transmitted usage and playback patterns to third-party Firebase/Google servers upon startup. This violated the "Privacy by Default" principle where no private user data should be transmitted without explicit consent.
**Learning:** Third-party analytics and crash reporting SDKs must be disabled by default. Telemetry should be entirely optional, and the first-run experience must respect user data ownership by requiring an explicit opt-in.
**Prevention:**
1. Initialize telemetry collection with a default value of `false`.
2. Load consent status dynamically from encrypted/secure local storage or standard local preferences (`SharedPreferences`).
3. Provide a clear, transparent settings UI control that informs users of the diagnostic purpose and allows them to toggle telemetry and revoke/grant consent easily.

## 2026-07-23 - [Deception-Free User Data Deletion]
**Privacy Risk:** The delete history and clear cache actions in settings were dummy placeholder/mock handlers that only displayed visual success notifications (SnackBar) without executing any underlying deletion. This created a deceptive user experience where sensitive private history and cached artwork files remained stored on the device.
**Learning:** Data deletion controls must be deception-free. They must execute concrete database and filesystem purging of private user data.
**Prevention:**
1. Implement real transactional methods in the local database to completely purge tables storing private logs/stats (`listening_history`, `listening_analytics`) and reset play tracking counters (`play_count`, `skip_count`, `last_played`) to 0/NULL.
2. Implement robust, recursive filesystem purge methods to completely delete cached artwork directories (`mudoo_art`) and temporary files.
3. Replace visual mock handlers in settings with real async service calls.

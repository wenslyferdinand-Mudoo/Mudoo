# MUDOO PRIVACY JOURNAL — PRIVACY GUARDIAN 🔒
**Scope:** Critical privacy learnings and architectural protections implemented in Mudoo.

## 2026-04-10 - [Telemetry Opt-In & Privacy by Default]
**Privacy Risk:** Firebase Analytics was initialized with collection enabled by default (`_enabled = true` and `setAnalyticsCollectionEnabled(true)`), which automatically transmitted usage and playback patterns to third-party Firebase/Google servers upon startup. This violated the "Privacy by Default" principle where no private user data should be transmitted without explicit consent.
**Learning:** Third-party analytics and crash reporting SDKs must be disabled by default. Telemetry should be entirely optional, and the first-run experience must respect user data ownership by requiring an explicit opt-in.
**Prevention:**
1. Initialize telemetry collection with a default value of `false`.
2. Load consent status dynamically from encrypted/secure local storage or standard local preferences (`SharedPreferences`).
3. Provide a clear, transparent settings UI control that informs users of the diagnostic purpose and allows them to toggle telemetry and revoke/grant consent easily.

## 2026-04-12 - [Deception-Free User Data Deletion]
**Privacy Risk:** Providing placeholder or mock UI actions for user data deletion (such as "Supprimer l'historique" or "Vider le cache") gives users a false sense of control over their data, retaining sensitive play history and cached metadata on-disk while presenting a completion message. This breaches user trust and violates "Privacy by Design" transparency principles.
**Learning:** User data deletion controls must trigger genuine, immediate backend purges. Playback tracking stats must be completely reset, history tables must be fully deleted, and transient on-disk media artwork assets must be securely purged upon request.
**Prevention:**
1. Back settings buttons with complete backend transaction operations on the database (e.g., executing actual SQL DELETE commands) and file system (e.g., recursive deletion of cache directories).
2. Reset related track attributes (such as `play_count` and `last_played`) when clearing history to prevent indirect leakage of listening patterns.

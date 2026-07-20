# MUDOO PRIVACY JOURNAL — PRIVACY GUARDIAN 🔒
**Scope:** Critical privacy learnings and architectural protections implemented in Mudoo.

## 2026-04-10 - [Telemetry Opt-In & Privacy by Default]
**Privacy Risk:** Firebase Analytics was initialized with collection enabled by default (`_enabled = true` and `setAnalyticsCollectionEnabled(true)`), which automatically transmitted usage and playback patterns to third-party Firebase/Google servers upon startup. This violated the "Privacy by Default" principle where no private user data should be transmitted without explicit consent.
**Learning:** Third-party analytics and crash reporting SDKs must be disabled by default. Telemetry should be entirely optional, and the first-run experience must respect user data ownership by requiring an explicit opt-in.
**Prevention:**
1. Initialize telemetry collection with a default value of `false`.
2. Load consent status dynamically from encrypted/secure local storage or standard local preferences (`SharedPreferences`).
3. Provide a clear, transparent settings UI control that informs users of the diagnostic purpose and allows them to toggle telemetry and revoke/grant consent easily.

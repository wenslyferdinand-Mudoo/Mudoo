# MUDOO PRIVACY JOURNAL — PRIVACY GUARDIAN 🔒
**Scope:** Critical privacy learnings and architectural protections implemented in Mudoo.

## 2026-04-10 - [Telemetry Opt-In & Privacy by Default]
**Privacy Risk:** Firebase Analytics was initialized with collection enabled by default (`_enabled = true` and `setAnalyticsCollectionEnabled(true)`), which automatically transmitted usage and playback patterns to third-party Firebase/Google servers upon startup. This violated the "Privacy by Default" principle where no private user data should be transmitted without explicit consent.
**Learning:** Third-party analytics and crash reporting SDKs must be disabled by default. Telemetry should be entirely optional, and the first-run experience must respect user data ownership by requiring an explicit opt-in.
**Prevention:**
1. Initialize telemetry collection with a default value of `false`.
2. Load consent status dynamically from encrypted/secure local storage or standard local preferences (`SharedPreferences`).
3. Provide a clear, transparent settings UI control that informs users of the diagnostic purpose and allows them to toggle telemetry and revoke/grant consent easily.

## 2026-04-12 - [Automated Log Scrubbing & Privacy by Design]
**Privacy Risk:** Logging raw exceptions, track/playlist details, email addresses, and local file paths presents a user metadata leak. This can unintentionally expose user identity, listening habits, and local directory configurations.
**Learning:** Developers often log variables (like track titles or folder paths) for debugging. Rather than hoping developers manually sanitize every single print or log statement, loggers themselves must implement automated, centralized log scrubbing rules as a critical "Privacy by Design" defense.
**Prevention:**
1. Maintain centralized sanitization methods in both Logger classes (`lib/core/logger.dart` and `lib/utils/logger.dart`).
2. Implement precise regex scrubbing rules to catch emails, Unix/Windows absolute and platform directories, media file names, API keys/secrets/bearer auth, 32+ character hex strings, and specific track/playlist log prefixes.
3. Automatically redact AI/prompt inference inputs or outputs to protect local conversation and semantic query history.

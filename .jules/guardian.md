# MUDOO PRIVACY JOURNAL — PRIVACY GUARDIAN 🔒
**Scope:** Critical privacy learnings and architectural protections implemented in Mudoo.

## 2026-04-10 - [Telemetry Opt-In & Privacy by Default]
**Privacy Risk:** Firebase Analytics was initialized with collection enabled by default (`_enabled = true` and `setAnalyticsCollectionEnabled(true)`), which automatically transmitted usage and playback patterns to third-party Firebase/Google servers upon startup. This violated the "Privacy by Default" principle where no private user data should be transmitted without explicit consent.
**Learning:** Third-party analytics and crash reporting SDKs must be disabled by default. Telemetry should be entirely optional, and the first-run experience must respect user data ownership by requiring an explicit opt-in.
**Prevention:**
1. Initialize telemetry collection with a default value of `false`.
2. Load consent status dynamically from encrypted/secure local storage or standard local preferences (`SharedPreferences`).
3. Provide a clear, transparent settings UI control that informs users of the diagnostic purpose and allows them to toggle telemetry and revoke/grant consent easily.

## 2026-04-11 - [Automated Logger Sanitization & Log Data Scrubbing]
**Privacy Risk:** System logging utilities frequently capture context dynamically, including user identifiers, email addresses, absolute local file system paths, database file locations, song and playlist names, search terms, stack traces, and AI chat prompts/responses. Standard developer logs printed in debug/development builds or persisted on disk can inadvertently leak this sensitive personal information, leading to telemetry, exposure, or offline security violations.
**Learning:** System loggers must act as the ultimate, automated gatekeeper for privacy. Relying on developers to manually redact private fields before logging is fragile and prone to human error. Built-in, high-performance regex scrubbing of logging inputs guarantees that private data never reaches local stdout or debug consoles.
**Prevention:**
1. Maintain robust, compile-safe log scrubbers at the logger entry point to dynamically sanitize strings against emails, file/database paths, credentials, song/playlist names, AI prompts, and UUIDs.
2. Ensure stack traces and exception errors are mapped to sanitized representations (e.g. `StackTrace.fromString`) to strip out physical user directory paths before printing.
3. Expose testable sanitization helper APIs (`sanitizeForTesting`) under `@visibleForTesting` to enforce systematic unit-test coverage of all log-scrubbing patterns.

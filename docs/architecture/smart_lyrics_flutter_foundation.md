# Smart Lyrics Engine — Flutter Integration Foundation

## 1. Scope of this Stage

Set up the mobile-side plumbing to consume the Smart Lyrics Engine without breaking the current lyrics experience.

- Introduce a dedicated feature module (`lib/features/smart_lyrics/`).
- Define providers, caches, and services that wrap existing `LyricsService`/`LyricsRepository` without duplicating logic.
- Prepare Hive adapters/boxes for AI payloads and job tracking.
- Bridge with the future NestJS API via a clean HTTP client.
- Keep Now Playing and other screens working with current plain-text lyrics until AI data arrives.

No UI redesign yet—focus on data flow, caching, and backward compatibility.

---

## 2. Project Layout (incremental additions)

```
lib/
├── features/
│   ├── lyrics/                     # existing module (keep as source of truth)
│   └── smart_lyrics/
│       ├── data/
│       │   ├── models/             # Hive/adapters (Segment, WordTiming, etc.)
│       │   ├── repositories/       # orchestration between Hive + SQLite + API
│       │   └── datasources/        # remote (API) + local (Hive)
│       ├── presentation/
│       │   ├── controllers/        # Riverpod notifiers/providers
│       │   └── widgets/            # new SmartLyrics widgets (future)
│       └── services/
│           └── smart_lyrics_api_service.dart
├── providers/
│   └── lyrics_providers.dart       # relocate new providers here (or submodule)
└── services/
    └── hive_database_service.dart  # extend to register new boxes
```

Maintain the existing `lib/core/services/lyrics_service.dart` only as a compatibility wrapper until full migration (see §9).

---

## 3. Hive Integration

### 3.1 New boxes
- `lyrics_segments`: caches AI payloads per `trackId`.
- `lyrics_jobs`: stores job status (queued/processing/failed/completed, timestamps, last error).

### 3.2 Adapter definitions
Create `lib/features/smart_lyrics/data/models/adapters/` with Hive type adapters:

| Class | Fields |
|-------|--------|
| `HiveSegment` | `id`, `start`, `end`, `text`, `confidence` |
| `HiveWordTiming` | `segmentId`, `word`, `start`, `end` |
| `HiveStructureBlock` | `type`, `label`, `segmentStart`, `segmentEnd` |
| `HiveEmotionScore` | `mood`, `score` |
| `HiveTranslationSegment` | `segmentId`, `text` |
| `HiveTranslationPack` | `language`, `segments`, `fullText` |
| `HiveLyricsPayload` | wraps all of the above + `hash`, `generatedAt`, `cachedAt`, `payloadVersion` |
| `HiveLyricsJobStatus` | `trackId`, `status`, `updatedAt`, `attempts`, `lastError` |

Register adapters during `HiveDatabaseService.initialize()` and open the boxes alongside the existing ones.

### 3.3 Cache manager
Implement `SmartLyricsCacheManager` with responsibilities:
- `Future<void> savePayload(CachedLyricsPayload payload)`
- `CachedLyricsPayload? getPayload(String trackId)` (null-aware, check version & TTL)
- `Future<void> removePayload(String trackId)`
- `Future<void> upsertJobStatus(LyricsJobStatus status)`
- `LyricsJobStatus? getJobStatus(String trackId)`
- `Future<void> purgeExpired(Duration ttl)`

Respect TTL and versioning to avoid stale data after schema changes.

---

## 4. Riverpod Providers

Create a dedicated provider file (`lib/features/smart_lyrics/presentation/controllers/lyrics_providers.dart`). Recommended providers:

1. `smartLyricsJobProvider(trackId)` (`AutoDisposeFutureProvider`) — fetches job status from cache/API.
2. `smartLyricsProvider(trackId)` (`AutoDisposeFutureProvider<SmartLyricsState>`) — orchestrates retrieval:
   - Check Hive payload.
   - If absent or outdated, trigger API fetch.
   - Merge with existing `LyricsRepository` (plain text fallback).
3. `smartLyricsSettingsProvider` — holds user preferences (auto-translate, show emotion overlay, data usage control).
4. `smartLyricsControllerProvider` — `StateNotifier` that exposes actions:
   - `requestGeneration(trackId)` (calls API, updates job status).
   - `refresh(trackId)` (force re-fetch remote → update cache).
   - `clearCache(trackId)`.

Leverage `ref.keepAlive()` + caching to avoid excessive API calls. Use `ref.listen` in key screens (Now Playing) to react to status changes.

---

## 5. HTTP Client & DTOs

Implement `SmartLyricsApiService` using Dio (already in app):

```dart
class SmartLyricsApiService {
  SmartLyricsApiService(this._dio);
  final Dio _dio;

  Future<LyricsJob> submitJob({required TrackEntity track, required File audioFile});
  Future<LyricsJob> getJobStatus(String trackId);
  Future<SmartLyricsPayload> fetchLyrics(String trackId);
}
```

- Base URL configurable via `AppConfig`.
- Attach auth token (Firebase or Mudoo session) in interceptors.
- Handle HTTP error mapping (429 quota, 404 job missing, 500 pipeline error).
- Deserialize using shared contracts (see backend doc). Add manual models in `lib/features/smart_lyrics/data/models/api/` matching the JSON schema.

---

## 6. Integration with Existing Lyrics Flow

1. **Repository bridge**: extend `LyricsRepository` to accept AI payloads:
   - Add method `Future<void> saveAiLyrics(SmartLyricsPayload payload)` that converts segments into `LyricLine` entries (for backwards compatibility) and stores raw JSON in Hive.
   - Store `ai_hash`, `ai_generated_at`, `source` in the lyrics table.

2. **Now Playing overlay**:
   - Keep using `_lyricsText` while migrating.
   - Introduce `SmartLyricsConsumer` widget (placeholder) that observes `smartLyricsProvider(trackId)` and yields either AI segments or fallback text.
   - Initially, just check if payload available → log debug info; UI enhancements come later.

3. **Job triggers**:
   - When track loads and lyrics missing, call `requestGeneration(track)` if not already queued.
   - Respect user settings (auto vs manual generation toggles).

4. **Error/fallback logic**:
   - If job failed, show `lyricsGenerationFailed` message (new i18n key) with retry button.
   - Cache failure reason in Hive job status for display.

---

## 7. Settings & Preferences

Add toggles in `UserSettingsService` (persist in Hive `preferences` box):
- `autoGenerateLyrics` (bool, default true on Wi-Fi only).
- `autoDownloadTranslations` (bool, default false).
- `lyricsCacheTtlDays` (int, default 30).

Expose as Riverpod provider so the Smart Lyrics providers can adapt behaviour (e.g., skip auto generation if disabled).

---

## 8. Security Hardening & Compliance

Implement the Smart Lyrics feature with production-grade security from day one:

### 8.1 Transport & Identity
- **Mutual TLS** between app and gateway enforced via certificate pinning (use `SecurityContext` + pinned SHA-256 SPKI hashes).
- Always attach Firebase (or Mudoo) ID token through an authenticated Dio interceptor; refresh tokens on 401 with exponential backoff and lock to avoid replay.
- Include a signed nonce (`X-Mudoo-Nonce`) per request to mitigate replay attacks; server validates freshness (±2 min) using Redis.

### 8.2 Payload Integrity & Confidentiality
- Encrypt Hive boxes holding lyrics payloads using `HiveAesCipher` with keys fetched from `SecureStorageService` (backed by OS keystore) and rotated every 30 days.
- Store audio hashes and job IDs in SQLite only after signing with HMAC (shared secret embedded via native secure storage) to detect tampering.
- Never persist raw audio in app storage; temporary uploads must be stored under app cache and deleted once the request returns.

### 8.3 Job Controls & Abuse Prevention
- Track per-track and per-user job submissions locally to avoid hammering backend when offline (e.g., `maxJobsPerTrackPerDay = 1`).
- Implement client-side guard that respects backend quota headers (`X-RateLimit-Remaining`). If quota exhausted, surface UX message and back off.
- Attach device fingerprint (hashed) to job submissions to assist backend anomaly detection.

### 8.4 Data Lifecycle & Privacy
- Honor user privacy settings: if user disables Smart Lyrics, immediately purge Hive payloads + job history.
- Expose manual “Clear Smart Lyrics Cache” action which wipes Hive boxes, secure storage keys, and resets providers.
- Respect parental controls: if account flagged `underAge`, disable auto generation and hide UI entry points.

### 8.5 Observability & Alerting (Client-side)
- Log security-relevant events (`lyrics_job_denied_quota`, `lyrics_payload_encryption_error`, `lyrics_cache_clear`) via Mudoo analytics with redaction of PII.
- Capture non-fatal exceptions (Sentry/Crashlytics) for encryption failures or tamper detections; include anonymized device info.

### 8.6 Build-Time Safeguards
- Add unit tests verifying Hive encryption toggle is enforced (fail fast if key missing).
- Integrate dependency audit (e.g., `flutter pub outdated --security`) in CI to track vulnerable packages in the Smart Lyrics stack.
- Gate merge requests on successful penetration test scripts (see backend counterpart) when available.

---

## 9. Testing Plan

- **Unit tests**: ensure cache manager, API service (with mocked Dio), and providers handle happy path + errors.
- **Integration tests**: use `http_mock_adapter` to simulate backend responses.
- **Widget tests**: stub provider results to verify fallback flows in Now Playing overlay.
- **Migration tests**: verify `LyricsRepository.saveAiLyrics` updates SQLite rows without overriding `isUserEdited` entries.

---

## 10. Migration from `core/services/lyrics_service.dart`

1. Mark `core/services/lyrics_service.dart` as legacy.
2. Gradually refactor callers to use `LyricsService` (feature module) + new Smart Lyrics layer.
3. Once all usages migrated, remove the legacy file to avoid double-maintenance.
4. Document breaking changes in `CHANGELOG.md`.

---

## 11. Next Steps After Foundation

1. Implement API client + cache manager with mocked backend endpoints.
2. Integrate providers in Now Playing and track detail screens (minimal UI changes).
3. Hook up job submission when lyrics absent (respect settings).
4. Add analytics instrumentation (events: `lyrics_job_submitted`, `lyrics_job_completed`, `lyrics_ai_displayed`).
5. Proceed to UI enhancements (dynamic highlighting, translations, emotion overlay) once the data flow is stable.

This document should serve as the blueprint for the Flutter groundwork before we inject real AI features.

/// Event type constants for Mudoo workflows.
/// All event types are centralized here to avoid string duplication.
class EventTypes {
  // ── Playback events ─────────────────────────────────────
  static const songPlayed = 'SONG_PLAYED';
  static const songPaused = 'SONG_PAUSED';
  static const songResumed = 'SONG_RESUMED';
  static const songSkipped = 'SONG_SKIPPED';
  static const playlistCompleted = 'PLAYLIST_COMPLETED';

  // ── App lifecycle events ─────────────────────────────────
  static const appOpened = 'APP_OPENED';
  static const appClosed = 'APP_CLOSED';
  static const sessionStarted = 'SESSION_STARTED';
  static const sessionEnded = 'SESSION_ENDED';

  // ── Library events ───────────────────────────────────────
  static const libraryScanStarted = 'LIBRARY_SCAN_STARTED';
  static const libraryScanCompleted = 'LIBRARY_SCAN_COMPLETED';
  static const newSongsAdded = 'NEW_SONGS_ADDED';
  static const duplicatesFound = 'DUPLICATES_FOUND';

  /// Triggered for incremental scan of new/changed files only.
  static const incrementalScanRequested = 'INCREMENTAL_SCAN_REQUESTED';
  static const incrementalScanCompleted = 'INCREMENTAL_SCAN_COMPLETED';

  // ── User interaction events ──────────────────────────────
  static const playlistCreated = 'PLAYLIST_CREATED';
  static const playlistModified = 'PLAYLIST_MODIFIED';
  static const favoriteAdded = 'FAVORITE_ADDED';
  static const favoriteRemoved = 'FAVORITE_REMOVED';

  // ── Analytics events ─────────────────────────────────────
  static const listeningTimeUpdated = 'LISTENING_TIME_UPDATED';
  static const userPreferenceDetected = 'USER_PREFERENCE_DETECTED';

  // ── Device / system events ───────────────────────────────
  static const deviceIdle = 'DEVICE_IDLE';
  static const deviceActive = 'DEVICE_ACTIVE';
  static const lowBattery = 'LOW_BATTERY';
  static const batteryCritical = 'BATTERY_CRITICAL';
  static const batteryCharging = 'BATTERY_CHARGING';
  static const headphonesConnected = 'HEADPHONES_CONNECTED';
  static const headphonesDisconnected = 'HEADPHONES_DISCONNECTED';

  // ── State intelligence events ────────────────────────────
  static const userStateChanged = 'USER_STATE_CHANGED';
  static const predictionReady = 'PREDICTION_READY';

  // ── Intelligence / AI events ─────────────────────────────

  /// Triggered to request Music DNA analysis for a track or batch.
  static const musicDnaAnalysisRequested = 'MUSIC_DNA_ANALYSIS_REQUESTED';
  static const musicDnaAnalysisCompleted = 'MUSIC_DNA_ANALYSIS_COMPLETED';

  /// Triggered to request mood detection based on listening history.
  static const moodDetectionRequested = 'MOOD_DETECTION_REQUESTED';
  static const moodDetected = 'MOOD_DETECTED';

  /// Triggered when listening prediction model updates its recommendations.
  static const listeningPredictionUpdated = 'LISTENING_PREDICTION_UPDATED';

  // ── System / maintenance events ──────────────────────────

  /// Triggered to request background maintenance (cleanup, index rebuild).
  static const backgroundMaintenanceRequested =
      'BACKGROUND_MAINTENANCE_REQUESTED';
  static const backgroundMaintenanceCompleted =
      'BACKGROUND_MAINTENANCE_COMPLETED';

  /// Triggered to collect a performance snapshot.
  static const performanceSnapshotRequested = 'PERFORMANCE_SNAPSHOT_REQUESTED';
  static const performanceSnapshotReady = 'PERFORMANCE_SNAPSHOT_READY';

  /// Triggered for self-optimization cycle (scheduler tuning, cache trim).
  static const selfOptimizationRequested = 'SELF_OPTIMIZATION_REQUESTED';
  static const selfOptimizationCompleted = 'SELF_OPTIMIZATION_COMPLETED';

  // ── Workflow lifecycle events ────────────────────────────

  /// Emitted by health monitor when a workflow completes successfully.
  static const workflowCompleted = 'WORKFLOW_COMPLETED';

  /// Emitted by health monitor when a workflow fails after all retries.
  static const workflowFailed = 'WORKFLOW_FAILED';

  /// Triggered to run the workflow health check cycle.
  static const workflowHealthCheck = 'WORKFLOW_HEALTH_CHECK';

  // ── Monetization events ───────────────────────────────────

  /// Emitted when a user upgrades/downgrades tier.
  static const userTierChanged = 'USER_TIER_CHANGED';

  /// Emitted when a user subscribes to a creator.
  static const userSubscribedToCreator = 'USER_SUBSCRIBED_TO_CREATOR';

  /// Emitted when a contextual ad decision is made.
  static const adDecisionMade = 'AD_DECISION_MADE';

  /// Emitted when an analytics event is queued locally.
  static const analyticsEventQueued = 'ANALYTICS_EVENT_QUEUED';

  /// Emitted when deferred sync uploads the offline queue.
  static const offlineSyncCompleted = 'OFFLINE_SYNC_COMPLETED';

  /// Emitted when privacy consent state changes.
  static const privacyConsentUpdated = 'PRIVACY_CONSENT_UPDATED';

  /// Emitted when a track promotion is activated.
  static const trackPromotionActivated = 'TRACK_PROMOTION_ACTIVATED';

  /// Emitted when the monetization report is generated.
  static const monetizationReportGenerated = 'MONETIZATION_REPORT_GENERATED';

  // ── 60-Day Update Cycle events ───────────────────────────

  /// Emitted when a 60-day update cycle is due on app open.
  static const updateCycleTriggered = 'UPDATE_CYCLE_TRIGGERED';

  /// Emitted when all update cycle phases complete.
  static const updateCycleCompleted = 'UPDATE_CYCLE_COMPLETED';

  /// Emitted when the update cycle report is written.
  static const updateCycleReportGenerated = 'UPDATE_CYCLE_REPORT_GENERATED';

  /// Emitted when a critical change requires manual approval before execution.
  static const updateApprovalRequired = 'UPDATE_APPROVAL_REQUIRED';

  // ── Guardian events ───────────────────────────────────────

  /// Auto-triggered on Windsurf boot (5-6s delay) to run full guardian pipeline.
  static const guardianBoot = 'GUARDIAN_BOOT';

  /// Trigger a guardian full scan on demand.
  static const guardianScanRequested = 'GUARDIAN_SCAN_REQUESTED';
  static const guardianScanCompleted = 'GUARDIAN_SCAN_COMPLETED';

  /// Emitted when the guardian detects an architecture violation.
  static const guardianViolationDetected = 'GUARDIAN_VIOLATION_DETECTED';

  /// Emitted when the guardian proposes a new intelligent module.
  static const guardianModuleProposed = 'GUARDIAN_MODULE_PROPOSED';

  /// Emitted when the guardian auto-applies a safe fix.
  static const guardianSafeFixApplied = 'GUARDIAN_SAFE_FIX_APPLIED';

  /// Emitted when the daily engineering report is written.
  static const guardianReportGenerated = 'GUARDIAN_REPORT_GENERATED';

  // ── Specification / Compliance events ────────────────────

  /// Trigger a full compliance check and report generation.
  static const specComplianceCheckRequested = 'SPEC_COMPLIANCE_CHECK_REQUESTED';
  static const specComplianceCheckCompleted = 'SPEC_COMPLIANCE_CHECK_COMPLETED';

  /// Emitted when a specification rule violation is detected at runtime.
  static const specRuleViolated = 'SPEC_RULE_VIOLATED';

  /// Emitted when the specification registry is initialized.
  static const specInitialized = 'SPEC_INITIALIZED';

  /// Triggered when resource policies need re-evaluation (battery/RAM/audio).
  static const specResourcePolicyTriggered = 'SPEC_RESOURCE_POLICY_TRIGGERED';

  // ── File / Module lifecycle events ───────────────────────

  /// Emitted when a new Dart file is created in the project.
  static const fileCreated = 'FILE_CREATED';

  /// Emitted when an existing Dart file is modified.
  static const fileModified = 'FILE_MODIFIED';

  /// Emitted when a new module/workflow/service is added to the project.
  static const moduleAdded = 'MODULE_ADDED';

  /// Trigger the full module completion pipeline on a specific file.
  static const moduleCompletionRequested = 'MODULE_COMPLETION_REQUESTED';
  static const moduleCompletionCompleted = 'MODULE_COMPLETION_COMPLETED';

  // ── Dev Automation events (development-mode only) ────────

  /// Trigger a full dev pipeline: analyze → fix → learn → report.
  static const devPipelineRequested = 'DEV_PIPELINE_REQUESTED';
  static const devPipelineCompleted = 'DEV_PIPELINE_COMPLETED';

  /// Trigger a standalone flutter analyze pass.
  static const devAnalysisRequested = 'DEV_ANALYSIS_REQUESTED';
  static const devAnalysisCompleted = 'DEV_ANALYSIS_COMPLETED';

  /// Trigger dart fix + flutter format pass.
  static const quickFixRequested = 'QUICK_FIX_REQUESTED';
  static const quickFixCompleted = 'QUICK_FIX_COMPLETED';

  /// Trigger dictionary learning from unknown words.
  static const dictionaryLearnRequested = 'DICTIONARY_LEARN_REQUESTED';
  static const dictionaryLearned = 'DICTIONARY_LEARNED';

  /// Trigger auto-apply of safe code patches.
  static const autoApplyRequested = 'AUTO_APPLY_REQUESTED';
  static const autoApplyCompleted = 'AUTO_APPLY_COMPLETED';

  /// Trigger engineering session report generation.
  static const engineeringReportRequested = 'ENGINEERING_REPORT_REQUESTED';
  static const engineeringReportGenerated = 'ENGINEERING_REPORT_GENERATED';

  // ── Lyrics events ─────────────────────────────────────────

  /// Emitted when lyrics are saved or updated for a track.
  static const lyricsUpdated = 'LYRICS_UPDATED';

  /// Emitted when synced lyrics become active during playback.
  static const lyricsLineChanged = 'LYRICS_LINE_CHANGED';

  /// Triggered to fetch lyrics for a track (online optional).
  static const lyricsFetchRequested = 'LYRICS_FETCH_REQUESTED';

  // ── Audio fingerprint / recognition events ────────────────

  /// Emitted when an audio fingerprint is computed for a track.
  static const fingerprintComputed = 'FINGERPRINT_COMPUTED';

  /// Triggered to process the offline recognition queue (network available).
  static const recognitionQueueFlushRequested =
      'RECOGNITION_QUEUE_FLUSH_REQUESTED';

  /// Emitted when a fingerprint is matched to a known track.
  static const trackIdentified = 'TRACK_IDENTIFIED';

  // ── Metadata enrichment events ────────────────────────────

  /// Triggered to process the enrichment queue (network available).
  static const enrichmentQueueFlushRequested =
      'ENRICHMENT_QUEUE_FLUSH_REQUESTED';

  /// Emitted when a track is enriched with metadata.
  static const trackEnriched = 'TRACK_ENRICHED';

  // ── Offline Wrapped Analytics events ─────────────────────

  /// Triggered to generate the yearly Wrapped snapshot.
  static const wrappedGenerationRequested = 'WRAPPED_GENERATION_REQUESTED';

  /// Emitted when a Wrapped snapshot is ready.
  static const wrappedSnapshotReady = 'WRAPPED_SNAPSHOT_READY';

  // ── Smart Playlist events ─────────────────────────────────

  /// Triggered to refresh all smart playlists.
  static const smartPlaylistRefreshRequested =
      'SMART_PLAYLIST_REFRESH_REQUESTED';

  /// Emitted when smart playlists are refreshed.
  static const smartPlaylistsRefreshed = 'SMART_PLAYLISTS_REFRESHED';

  // ── AI DJ Mode events ─────────────────────────────────────

  /// Triggered to start a new DJ session.
  static const djSessionStarted = 'DJ_SESSION_STARTED';

  /// Emitted when DJ queue is fully built.
  static const djQueueReady = 'DJ_QUEUE_READY';

  /// Emitted when DJ session ends.
  static const djSessionEnded = 'DJ_SESSION_ENDED';

  // ── Local Share (.mudoo) events ───────────────────────────

  /// Emitted when a .mudoo package is exported.
  static const sharePackageExported = 'SHARE_PACKAGE_EXPORTED';

  /// Emitted when a .mudoo package is imported.
  static const sharePackageImported = 'SHARE_PACKAGE_IMPORTED';

  // ── Multi-Device Session Transfer events ─────────────────

  /// Emitted when a session token is sent to another device.
  static const sessionTokenSent = 'SESSION_TOKEN_SENT';

  /// Emitted when a session token is received from another device.
  static const sessionTokenReceived = 'SESSION_TOKEN_RECEIVED';

  /// Emitted when session transfer to/from remote device completes.
  static const sessionTransferCompleted = 'SESSION_TRANSFER_COMPLETED';

  // ── Player command events ─────────────────────────────────

  /// Emitted when a track starts playing (UI command).
  static const playTrack = 'PLAY_TRACK';

  /// Emitted when playback is paused (UI command).
  static const pauseTrack = 'PAUSE_TRACK';

  /// Emitted when the user skips to the next track.
  static const nextTrack = 'NEXT_TRACK';

  /// Emitted when the user goes back to the previous track.
  static const previousTrack = 'PREVIOUS_TRACK';

  // ── Data mutation events ──────────────────────────────────

  /// Emitted after a track is inserted into the database.
  static const trackAdded = 'TRACK_ADDED';

  /// Emitted after a track is removed from the database.
  static const trackDeleted = 'TRACK_DELETED';

  /// Emitted after any playlist change (create / rename / reorder / delete).
  static const playlistUpdated = 'PLAYLIST_UPDATED';

  /// Emitted after user profile data changes.
  static const profileUpdated = 'PROFILE_UPDATED';

  /// Emitted after any app setting is persisted.
  static const settingsChanged = 'SETTINGS_CHANGED';

  // ── System sync events ────────────────────────────────────

  /// Emitted to request a MediaSession metadata refresh (lock screen / notification).
  static const mediaSessionSync = 'MEDIA_SESSION_SYNC';

  /// Emitted when the persistent playback notification needs to refresh.
  static const notificationUpdated = 'NOTIFICATION_UPDATED';

  /// Emitted to trigger the Android home-screen AppWidget update.
  static const widgetRefresh = 'WIDGET_REFRESH';
}

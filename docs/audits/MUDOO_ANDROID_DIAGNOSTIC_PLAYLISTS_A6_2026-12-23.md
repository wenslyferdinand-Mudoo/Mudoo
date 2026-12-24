
# MUDOO — Diagnostic Android install / playlists / listening stats / A6
Date: 23 December 2026.
Source refs: #162 (f75d8822ab3092de7ec38be8751d938d6ade21c8), #166 (ecdbda5b8aaa544537eb38b7c0a3e027c7595f77), #127 (5a5f1ce742065b1c061ea778b723d7808f017936), #168 workflow branch updated to 0550875adbb79c3c3a2f3ba4aaf79793041eac55.
Status: static findings confirmed; ARM64 build is queued in CI. Manifest findings and artifact SHA/size remain pending until the current run completes.

## 1. Android install failure — facts and pending evidence

Device reported by owner: Samsung Galaxy S9+, Android 10 / One UI 2.5 / ARM64. Installer recognizes APK; install fails. Normal Mudoo remains installed.

### Existing build configuration inspected on #166
- android/app/build.gradle.kts keeps namespace and defaultConfig.applicationId = com.mudoo.player.
- Debug build type adds applicationIdSuffix = ".diag" and resValue app_name = "Mudoo Diagnostic".
- Diagnostic variant expected package is com.mudoo.player.diag; normal Release package remains com.mudoo.player.
- android/app/src/main/AndroidManifest.xml has no explicit provider or permission declarations. It declares READ_EXTERNAL_STORAGE, READ_MEDIA_AUDIO, READ_MEDIA_IMAGES, FOREGROUND_SERVICE, WAKE_LOCK, MODIFY_AUDIO_SETTINGS, RECORD_AUDIO, Bluetooth permissions, INTERNET, ACCESS_NETWORK_STATE, ACCESS_WIFI_STATE, POST_NOTIFICATIONS, ACCESS_NOTIFICATION_POLICY, RECEIVE_BOOT_COMPLETED, FOREGROUND_SERVICE_MEDIA_PLAYBACK, FOREGROUND_SERVICE_DATA_SYNC and VIBRATE.
- The app manifest declares AudioService and MediaButtonReceiver, plus WorkManager SystemJobService. Plugin manifests may add providers/permissions at merge time.

### Cause not yet established
The normal app package/signing configuration was not changed. The .diag suffix is intended package isolation. A possible install conflict exists only if the final merged diagnostic manifest retains hard-coded provider authorities or custom permission names under com.mudoo.player instead of using the diagnostic applicationId. The source manifest alone cannot confirm this. Other possible causes (signature/version conflict, malformed APK, native ABI packaging, installer/storage issue) must not be assumed without Package Manager evidence.

### CI remediation in progress
PR #168 workflow branch ci/manual-android-debug-apk was updated at commit 0550875adbb79c3c3a2f3ba4aaf79793041eac55:
- Build diagnostic APK with flutter build apk --debug --target-platform android-arm64.
- Verify package com.mudoo.player.diag, launcher label, ARM64 native libraries and absence of other native ABIs.
- Copy generated merged Debug manifest from Gradle intermediates into the artifact.
- Generate a manifest audit listing provider authorities, permission and uses-permission declarations, and every literal com.mudoo.player attribute value excluding the ${applicationId} placeholder.
- Generate APK byte size and SHA-256; upload all evidence with the APK.
- Baseline artifact `mudoo-diagnostic-debug-apk-19` was downloaded and inspected: APK payload 259,871,694 bytes (~247.9 MiB). Its native libraries occupy approximately 63.9 MiB in arm64-v8a, 39.7 MiB in armeabi-v7a and 52.6 MiB in x86_64. Removing the two non-ARM64 ABI sets should remove about 92.3 MiB (~37% of the old APK) before any other packaging differences; the new exact size remains pending CI.
- No change to Release applicationId, Release signing config, production Firebase registration, or app source identifiers.

Current PR run: https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51295850855. At the time of this report, the four QA matrix jobs were running; no ARM64 artifact or manifest evidence was yet available. Do not mark build/manifest checks passed until the gated build job completes and its artifact is inspected.

## 2. Playlists — static call-graph findings (P1)

### Screens
- lib/ui/screens/playlists_screen.dart exists and uses playlistProvider for create/rename/delete/list.
- lib/ui/screens/playlist_detail_screen.dart exists and also uses playlistProvider, but PlaylistsScreen does not import or construct PlaylistDetailScreen.
- `lib/ui/screens/main_screen.dart` defines its bottom-navigation `_screens` as HomeScreen, LibraryScreen and ProfileScreen only; PlaylistsScreen is absent from that primary navigation stack.
- In playlists_screen.dart, the inspected system-playlist tile and user-playlist tile have empty onTap callbacks. Their detail navigation is therefore not wired in this screen.
- In lib/ui/screens/futurist_now_playing_screen.dart, the visible menu item “Add to Playlist” currently has an onTap that only calls Navigator.pop(context); it does not invoke a repository or show a playlist selection sheet in this code snapshot.
- This code evidence differs from the owner's observation of a playlist-selection window on the installed build. The installed binary may come from a different commit or a different player entry point; exact app version/SHA and the UI entry path must be captured before attributing that window to this source file.

### Persistence implementations and which paths are wired
1. Legacy lib/services/database_service.dart: DatabaseService.addTrackToPlaylist(playlistId, trackId) writes to legacy mudoo.db schema (playlists / playlist_tracks).
2. Core lib/core/database/database_service.dart: MudooDatabase.addTrackToPlaylist(...) writes to mudoo_library.db (playlists / playlist_tracks).
3. lib/data/repositories/playlist_repository_impl.dart: addTrackToPlaylist(playlistId, AudioTrack) delegates to lib/core/services/playlist_service.dart; manual playlists are serialized under SharedPreferences key mudoo_playlists. The same legacy service also uses MudooDatabase for smart playlist projections.
4. The currently inspected UI provider is not wired to item 3: lib/providers/playlist_provider.dart imports lib/features/playlist/services/playlist_service.dart, which delegates to lib/features/playlist/repositories/playlist_repository.dart; that repository uses MudooDatabase / SQLite mudoo_library.db and playlist_tracks.

### Conclusion / hypothesis
The codebase contains genuinely divergent playlist persistence paths, including mudoo.db, mudoo_library.db, and SharedPreferences JSON. The hypothesis of split persistence is credible as an architectural risk. However, in the inspected #162 code, the Now Playing “Add to Playlist” item is a no-op, so none of the three addTrackToPlaylist implementations can be claimed as the active call for that specific tap. The detail route is also unwired in the inspected screen. Do not merge stores or migrate playlist data as a quick fix.

### A6 follow-up
- [ ] Trace the exact installed build's Now Playing action and identify its widget/screen source.
- [ ] Wire the intended Add to Playlist action to the same provider/repository used by playlist listing and detail.
- [ ] Wire playlist tiles to PlaylistDetailScreen and pass the selected persisted playlist (or load by stable ID).
- [ ] Confirm create/add/detail/list/reopen all use one repository and one SQLite database.
- [ ] Add tests proving playlist-track relationship, ordering, empty state, duplicate add idempotency and restart persistence.
- [ ] Audit legacy call sites before deprecating any store. No deletion, migration, or data reset in this plan.

## 3. Portrait orientation — expected behavior

lib/main.dart on #162 explicitly sets SystemChrome.setPreferredOrientations to portraitUp and portraitDown. Landscape rotation is intentionally locked by design. Remove “rotation fails” from defect backlog; retain a compatibility check that portrait orientation remains stable.

## 4. Listening statistics — connect #127 accumulator to Phase 6 / A6

### Current display path
lib/ui/screens/home_screen.dart reads PlayHistoryService().totalPlayCount for the home “Écoutes” statistic, and uses getMostPlayed / getPlayCount for top-played tracks. A zero value indicates that the PlayHistoryService stats projection has not received recorded play events, or has not loaded/persisted them; it is not a scan-count issue.

### Implementation on PR #127 only (not merged)
- lib/core_engine/events/playback_session_accumulator.dart measures positive forward position deltas while playing; maximum accepted sample gap 2,000 ms; a session is eligible only after 1,000 ms listened.
- AudioEventBridge attaches to currentTrack/isPlaying/position notifiers, creates a session after playback position advances, and emits PLAYBACK_SESSION_RECORDED when the track changes, playback stops, or the bridge detaches, provided the measured duration meets the threshold.
- AppEventService.initialize() creates and attaches AudioEventBridge.
- PersistenceEngine subscribes to AppEventService and, on PLAYBACK_SESSION_RECORDED, writes MudooDatabase.recordPlayEvent(...) and then PlayHistoryService.recordPlayByIdStrict(...).
- main.dart on #127 calls _initializeAudioBackgroundService() before _initializePersistenceServices(), which initializes AppEventService and PersistenceEngine.
- PR #127 remains Draft and unmerged. The accumulator/event bridge/persistence wiring is not part of the current #162 base. It must not be described as active in the installed normal app or the #162/#166 diagnostic artifact without proving that exact build includes it.

### A6 follow-up for listening stats
- [ ] Confirm exact app build/commit used for physical test and whether #127 event bridge was included.
- [ ] Integrate session accumulator only through the authorized sequence; do not merge all of #127.
- [ ] Verify bridge attach order and event subscription before playback starts.
- [ ] Test short play (<1s), qualifying play (>=1s), pause/resume, seek, stop, next-track, app background/foreground and process termination.
- [ ] Verify exactly one session event per completed listening session and no count on a play command alone.
- [ ] Verify SQLite history and PlayHistoryService projection both update, and home total count refreshes.
- [ ] Verify failed persistence is surfaced/retried and stats survive restart.
- [ ] Keep time listened separate from number of play sessions; validate timezone/chronological aggregation.

## 5. Governance / status
- No changes to normal package ID, production signature, Firebase client, or normal app installation.
- No merge, uninstall, data deletion, migration, reset, or production deployment.
- Manifest inspection, ARM64 artifact build, APK size/SHA, and physical installation remain pending until evidence is retrieved.
- PR #127 remains untouched; its accumulator is a dependency/reference only.
- Phase 6 / A6 is expanded as backlog. No A6 feature implementation has been started in this diagnostic task.

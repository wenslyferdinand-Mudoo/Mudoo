// Mudoo Features barrel — all offline ecosystem extensions.
//
// All features in this layer are:
// - OFFLINE-FIRST (work without internet)
// - NON-DESTRUCTIVE (never overwrite user data)
// - INCREMENTALLY ACTIVATABLE (each module is independent)
//
// NOTE: Services that have a more complete implementation in core/services/
// are NOT re-exported here. Use core/services/ directly for:
//   analytics, ai_dj, local_share, media_scanner, recommendation.

// ── Lyrics — Synced + Karaoke display ───────────────────────
export 'lyrics/lyrics_model.dart';
export 'lyrics/lyrics_repository.dart';
export 'lyrics/services/lyrics_service.dart';

// ── Audio Fingerprint — Offline-first Shazam hybrid ─────────
export 'fingerprint/audio_fingerprint.dart';
export 'fingerprint/fingerprint_repository.dart';
export 'fingerprint/services/fingerprint_service.dart';

// ── Metadata Enrichment (v1 core) — Online optional, never destructive
export 'enrichment/metadata_enrichment_service.dart'
    hide MetadataEnrichmentService;

// ── Metadata Enrichment (v2) — uses MediaTrack model ─────────
export 'metadata/repositories/artwork_repository.dart';
export 'metadata/services/cover_art_fetch_service.dart';
export 'metadata/services/metadata_enrichment_service.dart';

// ── Offline Wrapped Analytics — Yearly local report ──────────
export 'wrapped/wrapped_analytics_engine.dart';

// ── Smart Playlist Engine — Rule-based auto playlists ────────
export 'smart_playlist/smart_playlist_engine.dart';

// ── Multi-Device Session Transfer — WiFi Direct / BLE ────────
export 'session_transfer/session_transfer_service.dart';

// ── Media Library Intelligence — FTS Index + MediaTrack model ─
export 'media_library/models/media_track.dart';
export 'media_library/services/media_index.dart';

// ── Playlist Service — CRUD + smart playlists ────────────────
export 'playlist/repositories/playlist_repository.dart';
export 'playlist/services/playlist_service.dart';

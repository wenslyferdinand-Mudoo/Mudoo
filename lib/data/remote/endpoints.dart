// cspell:disable
import '../../core/config/env.dart';

/// ============================================================
/// API ENDPOINTS — All remote URLs in one place
/// Base URL is driven by Env.apiBaseUrl (dev / staging / prod)
/// ============================================================
class Endpoints {
  Endpoints._();

  static String get _base => Env.apiBaseUrl;

  // ── Auth ──────────────────────────────────────────────────
  static String get login          => '$_base/auth/login';
  static String get register       => '$_base/auth/register';
  static String get refreshToken   => '$_base/auth/refresh';
  static String get logout         => '$_base/auth/logout';

  // ── User ──────────────────────────────────────────────────
  static String get profile        => '$_base/user/profile';
  static String get updateProfile  => '$_base/user/profile';

  // ── Library Sync ──────────────────────────────────────────
  static String get syncLibrary    => '$_base/library/sync';
  static String get uploadMetadata => '$_base/library/metadata';

  // ── Playlists (cloud backup) ───────────────────────────────
  static String get playlists              => '$_base/playlists';
  static String playlist(String id)        => '$_base/playlists/$id';
  static String playlistTracks(String id)  => '$_base/playlists/$id/tracks';

  // ── Metadata enrichment ───────────────────────────────────
  static String get enrichTrack    => '$_base/metadata/enrich';
  static String get coverArt       => '$_base/metadata/cover';
  static String get lyrics         => '$_base/metadata/lyrics';

  // ── Analytics ─────────────────────────────────────────────
  static String get trackEvent     => '$_base/analytics/event';
}

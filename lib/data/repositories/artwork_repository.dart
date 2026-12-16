// cspell:disable
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/database/database_service.dart';
import '../../services/metadata_service.dart';

/// Minimal identity snapshot of a live track after a library rescan.
/// Using URI + durationMs together avoids false positives when two
/// different files share the same path after a system restore.
class TrackIdentity {
  const TrackIdentity({
    required this.id,
    required this.uri,
    this.durationMs,
  });

  final String id;
  final String uri;
  final int? durationMs;
}

/// ============================================================
/// ARTWORK REPOSITORY — Source unique de vérité pour les covers
/// ============================================================
///
/// Priorité de résolution :
///   1. Cover personnalisée persistée (MudooDatabase artwork_covers)
///   2. Cover personnalisée en cache mémoire (UserEditableMetadata)
///   3. Artwork embarqué / récupéré (AudioTrack.albumArtPath)
///   4. null → widget affiche placeholder Mudoo par défaut
///
/// Fonctionnalités :
///   - Persistance SQLite (table artwork_covers, MudooDatabase)
///   - Cache mémoire Map<trackId, path>
///   - ValueNotifier par morceau → aucun rebuild global
///   - Clé primaire : track_id / Clé secondaire : track_uri
///   - Survit aux rescannages de bibliothèque
///   - Invalidation ciblée, warmUp batch
class ArtworkRepository {
  // ── Singleton ─────────────────────────────────────────────
  static final ArtworkRepository _instance = ArtworkRepository._internal();
  factory ArtworkRepository() => _instance;
  ArtworkRepository._internal();

  static const String _table = 'artwork_covers';

  // ── SQLite-backed custom covers (loaded at startup) ───────
  /// trackId → cover file path (only user-set covers)
  final Map<String, String> _customCovers = {};

  // ── Resolved path cache ───────────────────────────────────
  /// trackId → resolved local path  (null = "no artwork, already checked")
  final Map<String, String?> _resolved = {};

  /// Per-track notifiers for reactive UI — ValueListenableBuilder only
  final Map<String, ValueNotifier<String?>> _notifiers = {};

  bool _initialized = false;

  final MudooDatabase _db   = MudooDatabase();
  final _meta = MetadataService();

  // ── Initialisation ────────────────────────────────────────

  /// Call once at app startup (step 5.5 in InitializationManager).
  /// Loads all persisted custom covers from SQLite into memory.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    final db = await _db.database;
    final rows = await db.query(_table);
    for (final row in rows) {
      final id   = row['track_id'] as String?;
      final path = row['cover_path'] as String?;
      if (id != null && path != null && path.isNotEmpty) {
        _customCovers[id] = path;
      }
    }
  }

  // ── Public API — lecture ──────────────────────────────────

  /// Sync — returns the already-resolved path or null if not yet resolved.
  String? pathSync(String trackId) => _resolved[trackId];

  /// Whether this trackId has been through resolve() at least once.
  bool isResolved(String trackId) => _resolved.containsKey(trackId);

  /// Async resolve with full 4-level fallback chain.
  /// Returns cached result instantly on repeat calls.
  Future<String?> resolve(String trackId, {String? albumArtPath}) async {
    if (_resolved.containsKey(trackId)) return _resolved[trackId];

    // Priority 1 — MudooDatabase-persisted custom cover
    final persisted = _customCovers[trackId];
    if (persisted != null && persisted.isNotEmpty) {
      if (await File(persisted).exists()) return _commit(trackId, persisted);
    }

    // Priority 2 — MetadataService cache (SharedPreferences, sync)
    final cached = _meta.getCachedCustomCoverPath(trackId);
    if (cached != null && cached.isNotEmpty) {
      if (await File(cached).exists()) return _commit(trackId, cached);
    }

    // Priority 3 — embedded / fetched album art
    if (albumArtPath != null && albumArtPath.isNotEmpty) {
      if (await File(albumArtPath).exists()) return _commit(trackId, albumArtPath);
    }

    // No artwork
    return _commit(trackId, null);
  }

  /// Get (or lazily create) the per-track ValueNotifier.
  /// Use inside ValueListenableBuilder — no global rebuilds.
  ValueNotifier<String?> notifierFor(String trackId) =>
      _notifiers.putIfAbsent(
        trackId,
        () => ValueNotifier<String?>(_resolved[trackId]),
      );

  // ── Public API — écriture ─────────────────────────────────

  /// Persist a user-chosen cover for a track.
  /// [trackUri] = track.filePath used as secondary key for post-rescan recovery.
  Future<void> saveCustomArtwork(
    String trackId, {
    String? trackUri,
    required String coverPath,
  }) async {
    _customCovers[trackId] = coverPath;

    final db = await _db.database;
    await db.insert(_table, {
      'track_id'  : trackId,
      'track_uri' : trackUri,
      'cover_path': coverPath,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    // Force re-resolve with new cover taking priority
    _resolved.remove(trackId);
    await resolve(trackId);
    _notifiers[trackId]?.value = _resolved[trackId];
  }

  /// Remove persisted custom cover for a track.
  /// After removal, automatically re-resolves via the fallback chain
  /// (embedded art → null) and notifies all listening widgets.
  /// [albumArtPath] — embedded/fetched art path to fall back to if available.
  Future<void> removeCustomArtwork(String trackId, {String? albumArtPath}) async {
    _customCovers.remove(trackId);
    final db = await _db.database;
    await db.delete(_table, where: 'track_id = ?', whereArgs: [trackId]);
    _resolved.remove(trackId);
    // Re-resolve so the widget shows embedded art (or nothing) immediately
    await resolve(trackId, albumArtPath: albumArtPath);
    _notifiers[trackId]?.value = _resolved[trackId];
  }

  // ── URI-based repair after rescan ─────────────────────────

  /// Call after a library rescan with the updated {trackId → TrackIdentity}.
  /// Matches covers by URI first, then validates with duration ±2 s to
  /// prevent false positives when two files share the same path after a
  /// system restore.
  /// Returns the number of covers successfully migrated.
  Future<int> repairAfterRescan(Map<String, TrackIdentity> liveIdentities) async {
    // Build reverse map: uri → TrackIdentity
    final uriToIdentity = <String, TrackIdentity>{
      for (final e in liveIdentities.entries) e.value.uri: e.value,
    };

    final liveIds = liveIdentities.keys.toSet();
    final db      = await _db.database;
    final rows    = await db.query(_table);
    int migrated  = 0;

    for (final row in rows) {
      final oldId   = row['track_id']   as String?;
      final uri     = row['track_uri']  as String?;
      final path    = row['cover_path'] as String?;

      if (oldId == null || path == null) continue;
      if (liveIds.contains(oldId)) continue;   // still alive, nothing to do
      if (uri == null) continue;               // no URI to match against

      final candidate = uriToIdentity[uri];
      if (candidate == null) continue;         // URI not in live library

      // Duration guard — skip if both have a duration and they differ > 2 s
      final storedDuration = row['duration_ms'] as int?;
      if (storedDuration != null && candidate.durationMs != null) {
        if ((storedDuration - candidate.durationMs!).abs() > 2000) continue;
      }

      final newId = candidate.id;

      // Migrate: remove old, insert new
      await db.delete(_table, where: 'track_id = ?', whereArgs: [oldId]);
      await db.insert(_table, {
        'track_id'   : newId,
        'track_uri'  : uri,
        'cover_path' : path,
        'updated_at' : DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      // Update memory cache
      _customCovers.remove(oldId);
      _customCovers[newId] = path;
      _resolved.remove(oldId);
      _resolved.remove(newId); // force re-resolve on next access
      _notifiers[oldId]?.value = null;
      migrated++;
    }

    // Free stale notifiers and resolved entries for IDs no longer in library
    pruneNotifiers(liveIdentities.keys.toSet());
    return migrated;
  }

  // ── Notifier lifecycle ───────────────────────────────────

  /// Removes notifiers for track IDs no longer present in [liveIds].
  ///
  /// Safe to call after a library rescan. Does NOT call `.dispose()` on
  /// the removed notifiers — any widget still holding a reference via
  /// `ValueListenableBuilder` keeps working until it disposes itself.
  /// Once all widget references are dropped, the GC reclaims the objects.
  void pruneNotifiers(Set<String> liveIds) {
    _notifiers.removeWhere((id, _) => !liveIds.contains(id));
    _resolved.removeWhere((id, _) => !liveIds.contains(id));
  }

  // ── Invalidation ──────────────────────────────────────────

  /// Targeted invalidation — re-resolves and notifies only this track.
  Future<void> invalidate(String trackId, {String? albumArtPath}) async {
    _resolved.remove(trackId);
    await resolve(trackId, albumArtPath: albumArtPath);
    _notifiers[trackId]?.value = _resolved[trackId];
  }

  /// Full cache reset — use after a library rescan.
  /// Keeps SQLite data intact; only clears the resolved-path cache.
  void invalidateAll() {
    final keys = List<String>.from(_resolved.keys);
    _resolved.clear();
    for (final key in keys) {
      _notifiers[key]?.value = null;
    }
  }

  // ── Pre-warming ───────────────────────────────────────────

  /// Pre-warm cache for a batch of visible tracks (background isolate-safe).
  /// [albumArtPaths] maps trackId → albumArtPath (may be null).
  Future<void> warmUp(
    Iterable<String> trackIds,
    Map<String, String?> albumArtPaths,
  ) async {
    for (final id in trackIds) {
      if (!_resolved.containsKey(id)) {
        await resolve(id, albumArtPath: albumArtPaths[id]);
      }
    }
  }

  // ── Private ───────────────────────────────────────────────

  String? _commit(String trackId, String? path) {
    _resolved[trackId] = path;
    _notifiers[trackId]?.value = path;
    return path;
  }
}

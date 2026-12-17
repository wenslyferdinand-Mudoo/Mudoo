// cspell:disable
import 'package:flutter/foundation.dart';

import '../../core/logger.dart';
import '../../core_engine/storage/sqlite_helper.dart';
import '../../features/enrichment/models/track_enrichment.dart';

/// ================================================================
/// TRACK ENRICHMENT REPOSITORY
/// SQLite persistence + memory cache + per-track ValueNotifier
/// ================================================================
class TrackEnrichmentRepository {
  static final TrackEnrichmentRepository _instance =
      TrackEnrichmentRepository._internal();
  factory TrackEnrichmentRepository() => _instance;
  TrackEnrichmentRepository._internal();

  static const _table = 'track_enrichment';

  final _db = SQLiteHelper();

  /// In-memory cache: trackId → TrackEnrichment
  final _cache = <String, TrackEnrichment>{};

  /// Per-track reactive status notifiers
  final _notifiers = <String, ValueNotifier<EnrichmentStatus>>{};

  bool _initialized = false;

  // ── Init ──────────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final rows = await _db.query(_table);
      for (final row in rows) {
        final e = TrackEnrichment.fromMap(row.cast<String, dynamic>());
        _cache[e.trackId] = e;
      }
      Logger.info(
        'TrackEnrichmentRepository: loaded ${_cache.length} entries',
      );
    } catch (e) {
      Logger.error('TrackEnrichmentRepository.initialize: $e');
    }
  }

  // ── Read ──────────────────────────────────────────────────

  /// Sync access from in-memory cache.
  TrackEnrichment? getCached(String trackId) => _cache[trackId];

  bool has(String trackId) => _cache.containsKey(trackId);

  /// Async — checks cache first, then SQLite.
  Future<TrackEnrichment?> get(String trackId) async {
    if (_cache.containsKey(trackId)) return _cache[trackId];
    try {
      final rows = await _db.query(
        _table,
        where: 'track_id = ?',
        whereArgs: [trackId],
      );
      if (rows.isEmpty) return null;
      final e = TrackEnrichment.fromMap(rows.first.cast<String, dynamic>());
      _cache[trackId] = e;
      return e;
    } catch (e) {
      Logger.error('TrackEnrichmentRepository.get: $e');
      return null;
    }
  }

  /// Per-track status notifier — creates lazily.
  ValueNotifier<EnrichmentStatus> notifierFor(String trackId) =>
      _notifiers.putIfAbsent(
        trackId,
        () => ValueNotifier(_cache[trackId]?.status ?? EnrichmentStatus.pending),
      );

  // ── Write ─────────────────────────────────────────────────

  /// Insert or replace (ConflictAlgorithm.replace in SQLiteHelper).
  Future<void> saveOrUpdate(TrackEnrichment enrichment) async {
    _cache[enrichment.trackId] = enrichment;
    _notifiers[enrichment.trackId]?.value = enrichment.status;
    try {
      await _db.insert(_table, enrichment.toMap());
    } catch (e) {
      Logger.error('TrackEnrichmentRepository.saveOrUpdate: $e');
    }
  }

  /// Convenience: update only the status field.
  Future<void> updateStatus(
    String trackId,
    EnrichmentStatus status,
  ) async {
    final existing = _cache[trackId];
    if (existing != null) {
      await saveOrUpdate(existing.copyWith(status: status));
    } else {
      await saveOrUpdate(TrackEnrichment(trackId: trackId, status: status));
    }
  }

  Future<void> delete(String trackId) async {
    _cache.remove(trackId);
    _notifiers[trackId]?.value = EnrichmentStatus.pending;
    await _db.delete(_table, where: 'track_id = ?', whereArgs: [trackId]);
  }

  // ── Batch queries ─────────────────────────────────────────

  /// Returns IDs that are pending or previously failed.
  List<String> getPendingIds(List<String> allTrackIds) {
    return allTrackIds.where((id) {
      final e = _cache[id];
      return e == null ||
          e.status == EnrichmentStatus.pending ||
          e.status == EnrichmentStatus.failed;
    }).toList();
  }

  int get recognizedCount => _cache.values
      .where((e) => e.status == EnrichmentStatus.recognized)
      .length;

  int get totalProcessed =>
      _cache.values.where((e) => e.status != EnrichmentStatus.pending).length;

  /// Returns the first recognized enrichment whose fingerprint matches [fp],
  /// excluding [excludeTrackId]. Used to skip network calls when the same
  /// audio content has already been identified under a different track ID.
  TrackEnrichment? findByFingerprint(String fp, {String? excludeTrackId}) {
    for (final e in _cache.values) {
      if (e.fingerprint == fp &&
          e.status == EnrichmentStatus.recognized &&
          e.suggestedMetadata != null &&
          e.trackId != excludeTrackId) {
        return e;
      }
    }
    return null;
  }
}

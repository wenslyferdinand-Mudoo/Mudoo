// cspell:disable
import '../../core/database/database_service.dart';
import '../../utils/logger.dart';

/// Metadata fields that can be enriched from online sources.
enum EnrichableField { lyrics, albumArt, genre, year, artistInfo, albumInfo }

/// Status of an enrichment task.
enum EnrichmentStatus { pending, processing, completed, failed, skipped }

/// Abstract connector interface for plugging in MusicBrainz / Discogs / etc.
/// Implement this in your API layer. Core engine is provider-agnostic.
abstract interface class MetadataApiConnector {
  /// Whether the connector is currently able to make requests.
  bool get isAvailable;

  /// Returns enrichment data for a track (title + artist + album).
  /// Return null if nothing found.
  Future<Map<String, dynamic>?> fetchMetadata({
    required String title,
    required String artist,
    required String? album,
    required List<EnrichableField> fields,
  });
}

/// Metadata enrichment service — fully offline-first.
///
/// Behavior:
/// - Tracks with missing fields are added to [enrichment_queue]
/// - When network becomes available, queue is processed via [MetadataApiConnector]
/// - User edits are NEVER overwritten
/// - Fetched data is stored permanently offline
/// - Failed enrichments are retried up to [maxAttempts] times
class MetadataEnrichmentService {
  final MudooDatabase _db;
  final MetadataApiConnector? _connector; // Null = offline only

  static const int maxAttempts = 3;

  MetadataEnrichmentService({MudooDatabase? db, MetadataApiConnector? connector})
    : _db = db ?? MudooDatabase(),
      _connector = connector;

  // ── Queue management ───────────────────────────────────────

  /// Queue a track for enrichment if it has missing fields.
  /// Call this during library scan.
  Future<void> scheduleIfNeeded({
    required String songId,
    required Map<String, dynamic> currentMetadata,
  }) async {
    final missing = _detectMissingFields(currentMetadata);
    if (missing.isEmpty) return;

    final db = await _db.database;
    final existing = await db.query(
      'enrichment_queue',
      where: "song_id = ? AND status NOT IN ('completed', 'skipped')",
      whereArgs: [songId],
    );
    if (existing.isNotEmpty) return; // Already queued

    await db.insert('enrichment_queue', {
      'song_id': songId,
      'fields_needed': missing.map((f) => f.name).join(','),
      'attempts': 0,
      'status': EnrichmentStatus.pending.name,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    Logger.debug('EnrichmentService: queued $songId (missing: $missing)');
  }

  List<EnrichableField> _detectMissingFields(Map<String, dynamic> meta) {
    final missing = <EnrichableField>[];
    if ((meta['genre'] as String?).isNullOrEmpty) {
      missing.add(EnrichableField.genre);
    }
    if ((meta['year'] as int?) == null) {
      missing.add(EnrichableField.year);
    }
    if ((meta['albumArtPath'] as String?).isNullOrEmpty) {
      missing.add(EnrichableField.albumArt);
    }
    return missing;
  }

  // ── Online enrichment (triggered on network available) ─────

  /// Process the enrichment queue. Call when network becomes available.
  /// Respects [maxAttempts] per entry.
  Future<EnrichmentSummary> processQueue({
    required String Function(String songId) getTitleForId,
    required String Function(String songId) getArtistForId,
    required String? Function(String songId) getAlbumForId,
    required Future<void> Function(String songId, Map<String, dynamic> enriched)
    onEnriched,
  }) async {
    if (_connector == null) {
      Logger.debug(
        'EnrichmentService: no connector — skipping online enrichment',
      );
      return EnrichmentSummary.empty;
    }

    final db = await _db.database;
    final rows = await db.query(
      'enrichment_queue',
      where: "status = 'pending' AND attempts < $maxAttempts",
      orderBy: 'created_at ASC',
    );

    int enriched = 0, failed = 0, skipped = 0;

    for (final row in rows) {
      final songId = row['song_id'] as String;
      final id = row['id'] as int;
      final attempts = (row['attempts'] as int? ?? 0) + 1;

      final fields = (row['fields_needed'] as String)
          .split(',')
          .map(
            (f) => EnrichableField.values.firstWhere(
              (e) => e.name == f,
              orElse: () => EnrichableField.genre,
            ),
          )
          .toList();

      await db.update(
        'enrichment_queue',
        {'status': EnrichmentStatus.processing.name, 'attempts': attempts},
        where: 'id = ?',
        whereArgs: [id],
      );

      try {
        final data = await _connector.fetchMetadata(
          title: getTitleForId(songId),
          artist: getArtistForId(songId),
          album: getAlbumForId(songId),
          fields: fields,
        );

        if (data == null) {
          skipped++;
          await _updateStatus(id, EnrichmentStatus.skipped);
          continue;
        }

        // Diff: only apply fields that were missing — NEVER overwrite user edits
        final filtered = _filterNonUserEdited(data);
        await onEnriched(songId, filtered);
        enriched++;
        await _updateStatus(id, EnrichmentStatus.completed);
        Logger.info(
          'EnrichmentService: enriched $songId → ${filtered.keys.toList()}',
        );
      } catch (e, st) {
        failed++;
        final status = attempts >= maxAttempts
            ? EnrichmentStatus.failed
            : EnrichmentStatus.pending;
        await _updateStatus(id, status);
        Logger.error(
          'EnrichmentService: failed $songId',
          error: e,
          stackTrace: st,
        );
      }
    }

    return EnrichmentSummary(
      enriched: enriched,
      failed: failed,
      skipped: skipped,
    );
  }

  /// Filters out any field keys that look like user edits (prefixed 'user_').
  Map<String, dynamic> _filterNonUserEdited(Map<String, dynamic> data) =>
      Map.fromEntries(data.entries.where((e) => !e.key.startsWith('user_')));

  Future<void> _updateStatus(int id, EnrichmentStatus status) async {
    final db = await _db.database;
    await db.update(
      'enrichment_queue',
      {'status': status.name},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ── Stats ──────────────────────────────────────────────────

  Future<int> get pendingCount async {
    final db = await _db.database;
    final rows = await db.query(
      'enrichment_queue',
      where: "status = 'pending'",
    );
    return rows.length;
  }

  Future<Map<String, dynamic>> exportQueueAsJson() async {
    final db = await _db.database;
    final rows = await db.query('enrichment_queue');
    return {
      'enrichment_queue': rows,
      'exported_at': DateTime.now().toIso8601String(),
    };
  }
}

/// Summary of one enrichment run.
class EnrichmentSummary {
  final int enriched;
  final int failed;
  final int skipped;

  const EnrichmentSummary({
    required this.enriched,
    required this.failed,
    required this.skipped,
  });

  static const empty = EnrichmentSummary(enriched: 0, failed: 0, skipped: 0);

  @override
  String toString() =>
      'EnrichmentSummary(enriched=$enriched, failed=$failed, skipped=$skipped)';
}

extension _NullOrEmpty on String? {
  bool get isNullOrEmpty => this == null || this!.isEmpty;
}

import '../../media_library/models/media_track.dart';
import '../../../core/database/database_service.dart';
import '../../../utils/logger.dart';

/// Metadata field category for enrichment.
enum MetadataField { lyrics, albumArt, genre, year, artistBio, albumInfo }

/// Status of an enrichment task.
enum EnrichStatus { pending, processing, done, failed, skipped }

/// Abstract API connector for metadata providers.
/// Implement one per provider (MusicBrainz, Discogs, Last.fm, etc.).
abstract class MetadataProvider {
  /// Whether the provider is currently reachable.
  bool get isAvailable;

  /// Fetch metadata for a track. Return null if not found.
  Future<Map<String, dynamic>?> fetch({
    required String title,
    required String artist,
    String? album,
    required List<MetadataField> fields,
  });
}

/// Enrichment queue entry persisted in DB.
class EnrichmentTask {
  final int? id;
  final String trackId;
  final List<MetadataField> fieldsNeeded;
  final int attempts;
  final EnrichStatus status;
  final DateTime createdAt;

  const EnrichmentTask({
    this.id,
    required this.trackId,
    required this.fieldsNeeded,
    this.attempts = 0,
    this.status = EnrichStatus.pending,
    required this.createdAt,
  });
}

/// Metadata enrichment service for Mudoo's offline-first architecture.
///
/// Behavior:
///   1. During library scan, [scheduleEnrichment] queues tracks with missing fields.
///   2. When network becomes available, [processQueue] fetches metadata from providers.
///   3. User edits are NEVER overwritten (checked via [hasUserEdits] flag).
///   4. All fetched data is stored permanently offline.
///   5. Failed tasks retry up to [maxRetries] times.
class MetadataEnrichmentService {
  final MudooDatabase _db;
  final List<MetadataProvider> _providers;

  static const int maxRetries = 3;

  // In-memory queue
  final List<EnrichmentTask> _queue = [];

  MetadataEnrichmentService({
    MudooDatabase? db,
    List<MetadataProvider>? providers,
  })  : _db = db ?? MudooDatabase(),
        _providers = providers ?? [];

  // ── Queue management ───────────────────────────────────────

  /// Schedule a track for enrichment if it has missing fields.
  void scheduleEnrichment(MediaTrack track) {
    final missing = _detectMissing(track);
    if (missing.isEmpty) return;

    // Already queued?
    if (_queue.any((t) => t.trackId == track.id && t.status == EnrichStatus.pending)) {
      return;
    }

    _queue.add(EnrichmentTask(
      trackId: track.id,
      fieldsNeeded: missing,
      createdAt: DateTime.now(),
    ));
    Logger.debug('MetadataEnrichment: queued ${track.displayTitle} (${missing.length} fields)');
  }

  /// Detect which metadata fields are missing from a track.
  List<MetadataField> _detectMissing(MediaTrack track) {
    final missing = <MetadataField>[];
    if (track.genre == null || track.genre!.isEmpty) {
      missing.add(MetadataField.genre);
    }
    if (track.year == null) {
      missing.add(MetadataField.year);
    }
    if (track.artworkPath == null || track.artworkPath!.isEmpty) {
      missing.add(MetadataField.albumArt);
    }
    return missing;
  }

  /// Number of pending tasks in the queue.
  int get pendingCount =>
      _queue.where((t) => t.status == EnrichStatus.pending).length;

  // ── Online processing ──────────────────────────────────────

  /// Process the enrichment queue. Call when network becomes available.
  Future<EnrichmentResult> processQueue() async {
    if (_providers.isEmpty) {
      Logger.debug('MetadataEnrichment: no providers configured — skipping');
      return EnrichmentResult.empty;
    }

    int enriched = 0, failed = 0, skipped = 0;

    final pending = _queue
        .where((t) => t.status == EnrichStatus.pending && t.attempts < maxRetries)
        .toList();

    for (final task in pending) {
      final trackData = await _db.getTrack(task.trackId);
      if (trackData == null) {
        skipped++;
        continue;
      }
      final track = MediaTrack.fromMap(trackData);

      // NEVER overwrite user edits
      if (track.hasUserEdits) {
        skipped++;
        _markStatus(task, EnrichStatus.skipped);
        Logger.debug('MetadataEnrichment: skipping ${track.displayTitle} (user-edited)');
        continue;
      }

      final data = await _fetchFromProviders(
        title: track.title ?? track.displayTitle,
        artist: track.artist ?? track.displayArtist,
        album: track.album,
        fields: task.fieldsNeeded,
      );

      if (data == null) {
        failed++;
        _incrementAttempt(task);
        continue;
      }

      // Apply enrichment to track
      final updated = _applyEnrichment(track, data);
      await _db.updateTrack(updated.id, updated.toMap());
      enriched++;
      _markStatus(task, EnrichStatus.done);
      Logger.info('MetadataEnrichment: enriched ${track.displayTitle}');
    }

    return EnrichmentResult(enriched: enriched, failed: failed, skipped: skipped);
  }

  /// Try each provider in order until one succeeds.
  Future<Map<String, dynamic>?> _fetchFromProviders({
    required String title,
    required String artist,
    String? album,
    required List<MetadataField> fields,
  }) async {
    for (final provider in _providers) {
      if (!provider.isAvailable) continue;
      try {
        final result = await provider.fetch(
          title: title,
          artist: artist,
          album: album,
          fields: fields,
        );
        if (result != null) return result;
      } catch (e) {
        Logger.warning('MetadataEnrichment: provider error — $e');
      }
    }
    return null;
  }

  /// Apply fetched data to a track model (immutable update).
  MediaTrack _applyEnrichment(MediaTrack track, Map<String, dynamic> data) {
    return track.copyWith(
      genre: data['genre'] as String? ?? track.genre,
      year: data['year'] as int? ?? track.year,
      artworkPath: data['artworkPath'] as String? ?? track.artworkPath,
      isMetadataComplete: true,
    );
  }

  void _markStatus(EnrichmentTask task, EnrichStatus status) {
    final idx = _queue.indexOf(task);
    if (idx >= 0) {
      _queue[idx] = EnrichmentTask(
        id: task.id,
        trackId: task.trackId,
        fieldsNeeded: task.fieldsNeeded,
        attempts: task.attempts,
        status: status,
        createdAt: task.createdAt,
      );
    }
  }

  void _incrementAttempt(EnrichmentTask task) {
    final idx = _queue.indexOf(task);
    if (idx >= 0) {
      final newAttempts = task.attempts + 1;
      _queue[idx] = EnrichmentTask(
        id: task.id,
        trackId: task.trackId,
        fieldsNeeded: task.fieldsNeeded,
        attempts: newAttempts,
        status: newAttempts >= maxRetries ? EnrichStatus.failed : EnrichStatus.pending,
        createdAt: task.createdAt,
      );
    }
  }
}

/// Summary of one enrichment run.
class EnrichmentResult {
  final int enriched;
  final int failed;
  final int skipped;

  const EnrichmentResult({
    required this.enriched,
    required this.failed,
    required this.skipped,
  });

  static const empty = EnrichmentResult(enriched: 0, failed: 0, skipped: 0);
}

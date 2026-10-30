// cspell:disable
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/logger.dart';
import '../../data/repositories/artwork_repository.dart';
import '../../models/audio_track.dart';
import '../../services/database_service.dart';
import 'models/track_enrichment.dart';

/// ================================================================
/// ENRICHMENT APPLIER SERVICE
///
/// Responsibilities:
///   - Download HD cover from recognition result URL
///   - Apply recognized metadata fields to the tracks database
///   - Invalidate ArtworkRepository cache after cover update
///   - Never overwrite good existing data or user edits
/// ================================================================
class EnrichmentApplierService {
  static final EnrichmentApplierService _instance =
      EnrichmentApplierService._internal();
  factory EnrichmentApplierService() => _instance;
  EnrichmentApplierService._internal();

  static const _coverTimeout = Duration(seconds: 10);

  // ── Cover download ────────────────────────────────────────

  /// Downloads the cover from [coverUrl] and saves it locally.
  /// Returns the local file path, or null if download fails.
  Future<String?> downloadCover(String trackId, String coverUrl) async {
    try {
      final uri = Uri.tryParse(coverUrl);
      if (uri == null || uri.scheme != 'https') {
        Logger.warning(
          'EnrichmentApplierService: blocked non-HTTPS or invalid URL: $coverUrl',
        );
        return null;
      }

      final resp = await http
          .get(uri, headers: {'User-Agent': 'Mudoo/1.0'})
          .timeout(_coverTimeout);

      if (resp.statusCode != 200 || resp.bodyBytes.isEmpty) return null;

      const maxImageSizeBytes = 10 * 1024 * 1024; // 10MB safety threshold
      if (resp.bodyBytes.length > maxImageSizeBytes) {
        Logger.warning(
          'EnrichmentApplierService: cover image size (${resp.bodyBytes.length} bytes) exceeds limit',
        );
        return null;
      }

      final ct = resp.headers['content-type'] ?? '';
      if (!ct.contains('image/')) return null;

      final appDir = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(appDir.path, 'covers'));
      if (!dir.existsSync()) dir.createSync(recursive: true);

      final ext = ct.contains('png') ? 'png' : 'jpg';

      // Security: Sanitize trackId to prevent path traversal
      final safeTrackId = trackId.replaceAll(RegExp(r'[\\/]'), '_');
      final fileName = 'cover_${safeTrackId}_hd.$ext';
      final path = p.join(dir.path, fileName);

      // Security: Final check to ensure we are still inside the covers directory
      if (!p.isWithin(dir.path, path)) {
        Logger.warning(
          'EnrichmentApplierService: blocked potentially dangerous path: $path',
        );
        return null;
      }

      await File(path).writeAsBytes(resp.bodyBytes);
      return path;
    } catch (e) {
      Logger.error('EnrichmentApplierService.downloadCover($trackId): $e');
      return null;
    }
  }

  // ── Metadata apply ────────────────────────────────────────

  /// Applies fields from [result] to the tracks database.
  /// Only updates fields that are empty or contain generic placeholder values.
  /// Returns true if at least one field was updated.
  Future<bool> applyToTrack(
    AudioTrack track,
    RecognitionResult result, {
    String? localCoverPath,
  }) async {
    try {
      final db = DatabaseService();
      final updates = <String, dynamic>{};

      if (_shouldUpdate(track.title, result.title)) {
        updates['title'] = result.title;
      }
      if (_shouldUpdate(track.artist, result.artist)) {
        updates['artist'] = result.artist;
      }
      if (_shouldUpdate(track.album, result.album)) {
        updates['album'] = result.album;
      }
      if (_shouldUpdate(track.albumArtist, result.albumArtist)) {
        updates['album_artist'] = result.albumArtist;
      }
      if (_shouldUpdate(track.genre, result.genre)) {
        updates['genre'] = result.genre;
      }
      if (result.year != null && (track.year == null || track.year == 0)) {
        updates['year'] = result.year;
      }
      if (_shouldUpdate(track.language, result.language)) {
        updates['language'] = result.language;
      }
      if (result.trackNumber != null &&
          (track.trackNumber == null || track.trackNumber == 0)) {
        updates['track_number'] = result.trackNumber;
      }
      if (localCoverPath != null) {
        updates['album_art_path'] = localCoverPath;
      }

      if (updates.isEmpty) return false;

      for (final entry in updates.entries) {
        await db.updateTrackField(track.id, entry.key, entry.value);
      }

      // Refresh ArtworkRepository cache if cover changed
      if (localCoverPath != null) {
        await ArtworkRepository().invalidate(
          track.id,
          albumArtPath: localCoverPath,
        );
      }

      Logger.info(
        'EnrichmentApplierService: updated ${updates.keys.join(", ")} '
        'for "${track.title}"',
      );
      return true;
    } catch (e) {
      Logger.error('EnrichmentApplierService.applyToTrack(${track.id}): $e');
      return false;
    }
  }

  // ── Helpers ───────────────────────────────────────────────

  bool _shouldUpdate(String? existing, String? candidate) {
    if (candidate == null || candidate.trim().isEmpty) return false;
    if (existing == null || existing.trim().isEmpty) return true;
    final lower = existing.toLowerCase().trim();
    return _genericValues.any((g) => lower == g || lower.contains(g));
  }

  static const _genericValues = [
    'unknown',
    'unknown artist',
    'artiste inconnu',
    'inconnu',
    '<unknown>',
    'n/a',
    'various',
    'various artists',
  ];
}

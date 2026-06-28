import 'package:http/http.dart' as http;
import '../../../core/logger.dart';
import '../repositories/artwork_repository.dart';
import 'metadata_enrichment_service.dart';

/// Service responsible for fetching cover art from multiple online providers with fallback logic.
class CoverArtFetchService {
  final ArtworkRepository _artworkRepo;
  final List<MetadataProvider> _providers;

  CoverArtFetchService({
    ArtworkRepository? artworkRepo,
    List<MetadataProvider>? providers,
  })  : _artworkRepo = artworkRepo ?? ArtworkRepository(),
        _providers = providers ?? [];

  /// Fetches and caches cover art for a track.
  /// Returns the local path to the cached image, or null if not found.
  Future<String?> fetchAndCacheCover({
    required String title,
    required String artist,
    String? album,
  }) async {
    try {
      // 1. Try to fetch metadata (including cover URL) from providers
      for (final provider in _providers) {
        if (!provider.isAvailable) continue;

        try {
          final data = await provider.fetch(
            title: title,
            artist: artist,
            album: album,
            fields: [MetadataField.albumArt],
          );

          final coverUrl = data?['artworkUrl'] as String?;
          if (coverUrl != null && coverUrl.isNotEmpty) {
            // 2. Download and cache the image
            final cachedPath = await _downloadAndCache(coverUrl);
            if (cachedPath != null) {
              Logger.info('CoverArtFetchService: successfully fetched and cached cover for $title');
              return cachedPath;
            }
          }
        } catch (e) {
          Logger.warning('CoverArtFetchService: provider error — $e');
        }
      }

      Logger.info('CoverArtFetchService: no cover found for $title');
      return null;
    } catch (e, st) {
      Logger.error('CoverArtFetchService: error during fetch', 'cover_art_fetch_service', e, st);
      return null;
    }
  }

  /// Downloads an image from [url] and saves it via [ArtworkRepository].
  Future<String?> _downloadAndCache(String url) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;
        // The ArtworkRepository handles deduplication
        return await _artworkRepo.saveArtwork(bytes);
      }
      Logger.warning('CoverArtFetchService: failed to download image from $url (status: ${response.statusCode})');
      return null;
    } catch (e) {
      Logger.error('CoverArtFetchService: download error from $url', 'cover_art_fetch_service', e);
      return null;
    }
  }
}

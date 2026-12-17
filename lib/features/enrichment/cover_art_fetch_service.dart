// cspell:disable
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/logger.dart';
import '../../models/audio_track.dart';
import '../../services/database_service.dart';

/// ============================================================
/// COVER ART FETCH SERVICE — iTunes API Integration
/// ============================================================
/// Automatically fetches cover art from internet when connectivity
/// is available. Searches iTunes API and downloads album artwork.
///
/// Features:
/// - Connectivity-aware (only runs when online)
/// - Debounced processing (one request per track)
/// - Local caching of downloaded images
/// - Database update after successful download
/// ============================================================

class CoverArtFetchService {
  // ── Singleton ─────────────────────────────────────────────────
  static final CoverArtFetchService _instance =
      CoverArtFetchService._internal();
  factory CoverArtFetchService() => _instance;
  CoverArtFetchService._internal();

  // ── Dependencies ───────────────────────────────────────────────
  final _connectivity = Connectivity();

  // ── State ──────────────────────────────────────────────────────
  bool _isInitialized = false;
  bool _isProcessing = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  // ── Constants ──────────────────────────────────────────────────
  static const _iTunesSearchUrl = 'https://itunes.apple.com/search';
  static const _minDelayMs = 200; // Rate limiting between requests

  // ── Public API ─────────────────────────────────────────────────

  /// Initialize service and start listening to connectivity changes
  Future<void> initialize() async {
    if (_isInitialized) return;

    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      _onConnectivityChanged,
    );

    _isInitialized = true;
    Logger.info('[CoverArtFetchService] Initialized', 'COVER_ART');

    // Check current connectivity and process if online
    await _checkAndProcess();
  }

  /// Dispose service and cancel subscriptions
  Future<void> dispose() async {
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
    _isInitialized = false;
  }

  /// Manually trigger cover art fetching (useful after library scan)
  Future<void> processQueue() async {
    if (!_isInitialized) {
      Logger.warning('[CoverArtFetchService] Not initialized', 'COVER_ART');
      return;
    }
    await _checkAndProcess();
  }

  /// Check if a specific track needs cover art fetching
  bool needsCoverArt(AudioTrack track) {
    return track.albumArtPath == null || track.albumArtPath!.isEmpty;
  }

  // ── Private Methods ────────────────────────────────────────────

  Future<void> _onConnectivityChanged(List<ConnectivityResult> results) async {
    final hasConnection =
        results.isNotEmpty && results.any((r) => r != ConnectivityResult.none);

    if (hasConnection) {
      Logger.info(
        '[CoverArtFetchService] Connectivity restored, processing...',
        'COVER_ART',
      );
      await _processMissingCovers();
    }
  }

  Future<void> _checkAndProcess() async {
    final results = await _connectivity.checkConnectivity();
    final hasConnection =
        results.isNotEmpty && results.any((r) => r != ConnectivityResult.none);

    if (hasConnection) {
      await _processMissingCovers();
    } else {
      Logger.info(
        '[CoverArtFetchService] No connectivity, skipping',
        'COVER_ART',
      );
    }
  }

  Future<void> _processMissingCovers() async {
    if (_isProcessing) return;
    _isProcessing = true;

    try {
      // Get tracks without cover art
      final tracks = await _getTracksWithoutCoverArt();
      if (tracks.isEmpty) {
        Logger.info(
          '[CoverArtFetchService] No tracks need cover art',
          'COVER_ART',
        );
        return;
      }

      Logger.info(
        '[CoverArtFetchService] Processing ${tracks.length} tracks',
        'COVER_ART',
      );

      int successCount = 0;
      int failCount = 0;

      for (final track in tracks) {
        try {
          final success = await _fetchAndSaveCoverArt(track);
          if (success) {
            successCount++;
          } else {
            failCount++;
          }
          // Rate limiting
          await Future.delayed(const Duration(milliseconds: _minDelayMs));
        } catch (e) {
          Logger.error(
            '[CoverArtFetchService] Error processing track ${track.id}',
            'COVER_ART',
            e,
          );
          failCount++;
        }
      }

      Logger.info(
        '[CoverArtFetchService] Completed: $successCount success, $failCount failed',
        'COVER_ART',
      );
    } finally {
      _isProcessing = false;
    }
  }

  Future<List<AudioTrack>> _getTracksWithoutCoverArt() async {
    final db = DatabaseService().getDatabase();
    if (db == null) return [];
    try {
      final result = await db.rawQuery('''
        SELECT * FROM tracks
        WHERE (album_art_path IS NULL OR album_art_path = '')
        LIMIT 50
      ''');

      return result
          .map((m) => AudioTrack.fromMap(m as Map<String, dynamic>))
          .toList();
    } catch (e) {
      Logger.error(
        '[CoverArtFetchService] Failed to query tracks without cover art',
        'COVER_ART',
        e,
      );
      return [];
    }
  }

  Future<bool> _fetchAndSaveCoverArt(AudioTrack track) async {
    // Search iTunes API
    final searchTerm = '${track.title} ${track.artist}'.trim();
    if (searchTerm.isEmpty) return false;

    final url = Uri.parse(
      '$_iTunesSearchUrl?term=${Uri.encodeComponent(searchTerm)}&entity=song&limit=10',
    );

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return false;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final results = data['results'] as List<dynamic>?;
      if (results == null || results.isEmpty) return false;

      // Find best match
      String? artworkUrl;
      for (final result in results) {
        final resultMap = result as Map<String, dynamic>;

        // Try to match by artist name (case-insensitive)
        final resultArtist = (resultMap['artistName'] as String? ?? '')
            .toLowerCase();
        final trackArtist = track.artist.toLowerCase();

        if (resultArtist.contains(trackArtist) ||
            trackArtist.contains(resultArtist)) {
          // Get high-res artwork (replace 100x100 with 600x600)
          artworkUrl = (resultMap['artworkUrl100'] as String?)?.replaceAll(
            '100x100bb',
            '600x600bb',
          );
          if (artworkUrl != null) break;
        }
      }

      // Fallback: use first result if no artist match
      if (artworkUrl == null && results.isNotEmpty) {
        final firstResult = results.first as Map<String, dynamic>;
        artworkUrl = (firstResult['artworkUrl100'] as String?)?.replaceAll(
          '100x100bb',
          '600x600bb',
        );
      }

      if (artworkUrl == null) return false;

      final artUri = Uri.tryParse(artworkUrl);
      if (artUri == null || artUri.scheme != 'https') {
        Logger.warning(
          '[CoverArtFetchService] Blocked non-HTTPS artwork URL: $artworkUrl',
          'COVER_ART',
        );
        return false;
      }

      // Download artwork
      final imageResponse = await http
          .get(artUri)
          .timeout(const Duration(seconds: 15));
      if (imageResponse.statusCode != 200) return false;

      const maxImageSizeBytes = 10 * 1024 * 1024; // 10MB safety threshold
      if (imageResponse.bodyBytes.length > maxImageSizeBytes) {
        Logger.warning(
          '[CoverArtFetchService] Downloaded image size (${imageResponse.bodyBytes.length} bytes) exceeds maximum allowed limit',
          'COVER_ART',
        );
        return false;
      }

      // Save to local storage
      final localPath = await _saveCoverArt(track.id, imageResponse.bodyBytes);
      if (localPath == null) return false;

      // Update database
      await _updateTrackCoverArt(track.id, localPath);

      Logger.info(
        '[CoverArtFetchService] Cover art saved for: ${track.displayTitle}',
        'COVER_ART',
      );

      return true;
    } catch (e) {
      Logger.error(
        '[CoverArtFetchService] Failed to fetch cover for ${track.displayTitle}',
        'COVER_ART',
        e,
      );
      return false;
    }
  }

  Future<String?> _saveCoverArt(String trackId, List<int> bytes) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final coverDir = Directory(p.join(appDir.path, 'covers'));
      if (!await coverDir.exists()) {
        await coverDir.create(recursive: true);
      }

      // Security: Sanitize trackId to prevent path traversal
      final safeTrackId = trackId.replaceAll(RegExp(r'[\\/]'), '_');
      final fileName = '${safeTrackId}_cover.jpg';
      final filePath = p.join(coverDir.path, fileName);

      // Security: Final check to ensure we are still inside the covers directory
      if (!p.isWithin(coverDir.path, filePath)) {
        Logger.warning(
          '[CoverArtFetchService] Blocked potentially dangerous path: $filePath',
          'COVER_ART',
        );
        return null;
      }

      final file = File(filePath);
      await file.writeAsBytes(bytes);
      return filePath;
    } catch (e) {
      Logger.error(
        '[CoverArtFetchService] Failed to save cover art',
        'COVER_ART',
        e,
      );
      return null;
    }
  }

  Future<void> _updateTrackCoverArt(String trackId, String coverPath) async {
    final db = DatabaseService().getDatabase();
    if (db == null) return;
    try {
      await db.update(
        'tracks',
        {'album_art_path': coverPath},
        where: 'id = ?',
        whereArgs: [trackId],
      );
    } catch (e) {
      Logger.error(
        '[CoverArtFetchService] Failed to update track cover art',
        'COVER_ART',
        e,
      );
    }
  }
}

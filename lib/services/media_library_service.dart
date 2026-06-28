import 'dart:async';
import '../models/audio_track.dart';
import '../core/errors/exceptions.dart';
import '../features/media_library/repositories/track_repository.dart';
import 'music_scanner_service.dart';

/// ============================================
/// MEDIA LIBRARY SERVICE — Local Music Scanner
/// ============================================
/// Service haut niveau pour gérer la bibliothèque musicale.
/// Utilise MusicScannerService + MetadataService (id3tag).

class MediaLibraryService {
  static final MediaLibraryService _instance = MediaLibraryService._internal();
  factory MediaLibraryService() => _instance;
  MediaLibraryService._internal();

  final _scanner = MusicScannerService();
  final _trackRepo = TrackRepository();

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  List<AudioTrack> _cachedTracks = [];

  final _libraryUpdateController = StreamController<void>.broadcast();
  Stream<void> get libraryUpdates => _libraryUpdateController.stream;

  // ──────────────────────────────────────────
  // INITIALISATION
  // ──────────────────────────────────────────

  /// Initialise le service sans jamais lever d'exception
  Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;
  }

  // ──────────────────────────────────────────
  // SCAN & LECTURE
  // ──────────────────────────────────────────

  /// Retourne toutes les chansons (lecture depuis la DB ou scan réel via MusicScannerService)
  Future<List<AudioTrack>> getAllSongs({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedTracks.isNotEmpty) {
      return List.unmodifiable(_cachedTracks);
    }

    try {
      // Tenter de charger depuis la DB d'abord
      if (!forceRefresh) {
        final tracks = await _trackRepo.getAll();
        if (tracks.isNotEmpty) {
          _cachedTracks = tracks;
          return List.unmodifiable(_cachedTracks);
        }
      }

      // Si forceRefresh ou DB vide, scanner le disque
      _cachedTracks = await _scanner.scanAllAudio();

      // Sauvegarder les nouvelles pistes en DB
      if (_cachedTracks.isNotEmpty) {
        await _trackRepo.insertBatch(_cachedTracks);
      }

      _libraryUpdateController.add(null);
      return List.unmodifiable(_cachedTracks);
    } catch (e) {
      return List.unmodifiable(_cachedTracks);
    }
  }

  /// Progression du scan en temps réel
  Stream<ScanProgress> get scanProgress => _scanner.progressStream;

  bool get isScanning => _scanner.isScanning;

  // ──────────────────────────────────────────
  // ALBUMS / ARTISTES / GENRES (dérivés du cache)
  // ──────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getAllAlbums() async {
    final songs = await getAllSongs();
    final Map<String, Map<String, dynamic>> albums = {};
    for (final s in songs) {
      if (!albums.containsKey(s.album)) {
        albums[s.album] = {
          'name': s.album,
          'artist': s.artist,
          'trackCount': 0,
          'artPath': s.albumArtPath,
        };
      }
      albums[s.album]!['trackCount'] =
          (albums[s.album]!['trackCount'] as int) + 1;
    }
    return albums.values.toList();
  }

  Future<List<Map<String, dynamic>>> getAllArtists() async {
    final songs = await getAllSongs();
    final Map<String, int> artists = {};
    for (final s in songs) {
      artists[s.artist] = (artists[s.artist] ?? 0) + 1;
    }
    return artists.entries
        .map((e) => {'name': e.key, 'trackCount': e.value})
        .toList();
  }

  Future<List<Map<String, dynamic>>> getAllGenres() async {
    final songs = await getAllSongs();
    final Map<String, int> genres = {};
    for (final s in songs) {
      if (s.genre != null && s.genre!.isNotEmpty) {
        genres[s.genre!] = (genres[s.genre!] ?? 0) + 1;
      }
    }
    return genres.entries
        .map((e) => {'name': e.key, 'trackCount': e.value})
        .toList();
  }

  Future<List<Map<String, dynamic>>> getAllPlaylists() async => [];

  Future<List<AudioTrack>> getSongsFromAlbum(String albumName) async {
    final songs = await getAllSongs();
    return songs.where((s) => s.album == albumName).toList();
  }

  Future<List<AudioTrack>> getSongsFromArtist(String artistName) async {
    final songs = await getAllSongs();
    return songs.where((s) => s.artist == artistName).toList();
  }

  // ──────────────────────────────────────────
  // RECHERCHE
  // ──────────────────────────────────────────

  Future<List<AudioTrack>> searchSongs(String query) async {
    if (query.isEmpty) return [];
    try {
      final allSongs = await getAllSongs();
      final lowerQuery = query.toLowerCase();
      return allSongs.where((song) {
        return song.title.toLowerCase().contains(lowerQuery) ||
            song.artist.toLowerCase().contains(lowerQuery) ||
            song.album.toLowerCase().contains(lowerQuery);
      }).toList();
    } catch (e) {
      throw MediaScanException(
        'Erreur lors de la recherche: $e',
        code: 'SEARCH_ERROR',
        originalError: e,
      );
    }
  }

  // ──────────────────────────────────────────
  // ARTWORK
  // ──────────────────────────────────────────

  Future<List<int>?> getArtwork(String trackPath, {int size = 300}) async =>
      null;

  Future<List<int>?> getAlbumArtwork(
    String albumName, {
    int size = 500,
  }) async => null;

  // ──────────────────────────────────────────
  // UTILITAIRES
  // ──────────────────────────────────────────

  Future<void> refreshLibrary() async {
    _cachedTracks = [];
    await getAllSongs(forceRefresh: true);
  }

  void dispose() {
    _scanner.dispose();
    _libraryUpdateController.close();
  }
}

import 'dart:async';
import 'dart:convert';
import '../models/audio_track.dart';
import '../core/errors/exceptions.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/logger.dart';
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

  static const String _cacheKey = 'media_library_cached_tracks_v1';

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  List<AudioTrack> _cachedTracks = [];

  /// Accès synchrone au cache en mémoire (déjà chargé depuis SharedPreferences
  /// par [initialize]). Utilisé pour hydrater l'UI sans aucune latence.
  List<AudioTrack> get cachedTracks => List.unmodifiable(_cachedTracks);

  final _libraryUpdateController = StreamController<void>.broadcast();
  Stream<void> get libraryUpdates => _libraryUpdateController.stream;

  // ──────────────────────────────────────────
  // INITIALISATION
  // ──────────────────────────────────────────

  /// Initialise le service sans jamais lever d'exception
  Future<void> initialize() async {
    if (_isInitialized) return;
    await _loadPersistedCache();
    _isInitialized = true;
  }

  // ──────────────────────────────────────────
  // SCAN & LECTURE
  // ──────────────────────────────────────────

  /// Retourne toutes les chansons.
  ///
  /// Comportement :
  /// - Par défaut, retourne uniquement le cache persistant (aucun scan
  ///   implicite). Le cache vide signifie « aucune bibliothèque connue »,
  ///   pas « il faut scanner ».
  /// - `forceRefresh: true` est le SEUL moyen de déclencher un vrai scan
  ///   via `MusicScannerService`. Réservé à un scan déclenché par
  ///   l'utilisateur ou la politique de démarrage (`StartupScanPolicyService`).
  Future<List<AudioTrack>> getAllSongs({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      return List.unmodifiable(_cachedTracks);
    }

    try {
      _cachedTracks = await _scanner.scanAllAudio();
      await _persistCache();
      _libraryUpdateController.add(null);
      return List.unmodifiable(_cachedTracks);
    } catch (e) {
      Logger.error('MediaLibraryService.getAllSongs: $e');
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

  Future<void> replaceCachedTracks(
    List<AudioTrack> tracks, {
    bool notifyListeners = true,
  }) async {
    _cachedTracks = List<AudioTrack>.from(tracks, growable: false);
    await _persistCache();
    if (notifyListeners) {
      _libraryUpdateController.add(null);
    }
  }

  Future<void> _loadPersistedCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return;

      final decoded = jsonDecode(raw);
      if (decoded is! List) return;

      _cachedTracks = decoded
          .whereType<Map<String, dynamic>>()
          .map(AudioTrack.fromMap)
          .toList(growable: false);
    } catch (e) {
      Logger.error('MediaLibraryService._loadPersistedCache: $e');
    }
  }

  Future<void> _persistCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = _cachedTracks
          .map((t) => t.toMap())
          .toList(growable: false);
      await prefs.setString(_cacheKey, jsonEncode(payload));
    } catch (e) {
      Logger.error('MediaLibraryService._persistCache: $e');
    }
  }

  void dispose() {
    _scanner.dispose();
    _libraryUpdateController.close();
  }
}

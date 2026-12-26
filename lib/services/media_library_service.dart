import 'dart:async';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/audio_track.dart';
import '../core/errors/exceptions.dart';
import '../data/local/db/dao/track_dao.dart';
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

  /// Retourne toutes les chansons.
  ///
  /// SQLite est la source de vérité : au démarrage à froid on lit la
  /// bibliothèque persistée (instantané) au lieu de rescanner tout le
  /// système de fichiers. Le scan complet n'a lieu que si la base est
  /// vide (première installation) ou sur `forceRefresh` explicite ;
  /// ses résultats sont ensuite persistés pour les lancements suivants.
  Future<List<AudioTrack>> getAllSongs({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedTracks.isNotEmpty) {
      return List.unmodifiable(_cachedTracks);
    }

    if (!forceRefresh) {
      try {
        final persisted = await TrackDao().getAll();
        if (persisted.isNotEmpty) {
          _cachedTracks = await _dedupePersisted(persisted);
          return List.unmodifiable(_cachedTracks);
        }
      } catch (_) {}
    }

    try {
      final scanned = await _scanner.scanAllAudio();
      if (scanned.isNotEmpty || _cachedTracks.isEmpty) {
        // Canonicaliser AVANT mise en cache : l'id dérive du path
        // (hash). Sans ça, les ids en mémoire (chemin brut) diffèrent
        // des ids persistés (chemin canonique) et les jointures SQLite
        // (playlists, historique) ratent — titre ajouté invisible.
        _cachedTracks = canonicalizeTracks(scanned);
      }
      if (scanned.isNotEmpty) {
        unawaited(_persistScanResults(scanned));
      }
      _libraryUpdateController.add(null);
      return List.unmodifiable(_cachedTracks);
    } catch (e) {
      return List.unmodifiable(_cachedTracks);
    }
  }

  /// Persiste les résultats du scan en SQLite et retire les entrées
  /// dont le fichier a disparu du système de fichiers.
  ///
  /// Les chemins sont canonicalisés avant insertion : `/sdcard/...`,
  /// `/mnt/sdcard/...` et `/storage/self/primary/...` désignent tous
  /// `/storage/emulated/0/...`. Sans ça, un même fichier scanné via
  /// deux alias crée deux lignes (`path` UNIQUE ne voit que la chaîne
  /// brute). Les lignes obsolètes sous un ancien alias sont supprimées.
  /// Canonicalise les chemins pour la DÉDUPLICATION (comparaison
  /// insensible à la casse + alias Android) et conserve le chemin
  /// PHYSIQUE (`physicalScanPath`) tel quel : le stockage partagé est
  /// sensible à la casse pour les noms de fichiers — écrire la forme
  /// minuscule rend la piste injouable (ENOENT prouvé sur SM-G965U).
  /// Les chemins dupliqués (même fichier sous deux alias ou deux
  /// casses) sont éliminés — premier gagnant.
  static List<AudioTrack> canonicalizeTracks(List<AudioTrack> tracks) {
    final canonicalized = <AudioTrack>[];
    final seenPaths = <String>{};
    for (final t in tracks) {
      final canonical = MusicScannerService.canonicalScanPath(t.path);
      if (!seenPaths.add(canonical)) continue;
      // Le chemin persisté doit être la forme physique : alias
      // résolus, casse d'origine préservée.
      final physical = MusicScannerService.physicalScanPath(t.path);
      canonicalized.add(
        physical == t.path
            ? t
            // l'id dérive du path (hash) — il suit le chemin
            // physique persisté pour rester cohérent avec la ligne.
            : t.copyWith(id: AudioTrack.generateId(physical), path: physical),
      );
    }
    return canonicalized;
  }

  /// Clés SharedPreferences exposées au « Diagnostic du scan ».
  static const String diagRawCountKey = 'scan_diag_raw_count';
  static const String diagCanonicalCountKey = 'scan_diag_canonical_count';
  static const String diagScanAtKey = 'scan_diag_at';

  Future<void> _persistScanResults(List<AudioTrack> scanned) async {
    try {
      final dao = TrackDao();
      final canonicalized = canonicalizeTracks(scanned);
      // Comparaison en forme canonique (casse + alias ignorés) :
      // les chemins persistés sont physiques et ne sont JAMAIS
      // comparés en brut à la forme minuscule.
      final seenPaths = canonicalized
          .map((t) => MusicScannerService.canonicalScanPath(t.path))
          .toSet();
      await dao.insertAll(canonicalized);

      // Statistiques pour l'écran « Diagnostic du scan » :
      // alias ignorés = chemins bruts − chemins canoniques uniques.
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(diagRawCountKey, scanned.length);
        await prefs.setInt(diagCanonicalCountKey, canonicalized.length);
        await prefs.setInt(
          diagScanAtKey,
          DateTime.now().millisecondsSinceEpoch,
        );
      } catch (_) {}

      final scanPaths = seenPaths;
      final persisted = await dao.getAll();
      for (final old in persisted) {
        final oldCanonical = MusicScannerService.canonicalScanPath(old.path);
        // Doublon d'alias (la forme canonique vient d'être insérée)
        // ou fichier disparu du scan → suppression. La comparaison
        // "ancien alias" se fait sur la forme PHYSIQUE : une ligne
        // stockée en casse réelle n'est plus jamais "non canonique".
        final oldPhysical = MusicScannerService.physicalScanPath(old.path);
        if (!scanPaths.contains(oldCanonical) || old.path != oldPhysical) {
          try {
            await dao.deleteById(old.id);
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  /// Déduplique les lignes persistées dont le chemin canonique est
  /// identique (`/Music` vs `/music`, alias `/sdcard`, etc.) en
  /// supprimant les perdants. Le gagnant conserve son id — les
  /// références FK (playlists, historique) restent intactes.
  Future<List<AudioTrack>> _dedupePersisted(List<AudioTrack> rows) async {
    final groups = <String, List<AudioTrack>>{};
    for (final t in rows) {
      groups
          .putIfAbsent(MusicScannerService.canonicalScanPath(t.path), () => [])
          .add(t);
    }
    final dao = TrackDao();
    final result = <AudioTrack>[];
    for (final group in groups.values) {
      // Gagnant : la variante dont le fichier existe réellement sur
      // le disque (le stockage est sensible à la casse). À défaut,
      // la première occurrence — comportement déterministe.
      AudioTrack winner = group.first;
      for (final t in group) {
        if (File(t.path).existsSync()) {
          winner = t;
          break;
        }
      }
      result.add(winner);
      for (final t in group) {
        if (identical(t, winner)) continue;
        try {
          await dao.deleteById(t.id);
        } catch (_) {}
      }
    }
    return result;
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

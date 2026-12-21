// cspell:disable
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/database_service.dart';
import '../features/media_library/services/audio_categorizer.dart';
import '../services/media_library_service.dart';
import '../services/music_scanner_service.dart';
import '../models/audio_track.dart';
import '../core/logger.dart';

// ============================================================
// LIBRARY CATEGORIZED DATA
// ============================================================

/// Model for categorized library data, used for memoization.
class LibraryCategorizedData {
  final Map<String, List<AudioTrack>> byLanguage;
  final Map<String, List<AudioTrack>> byStyle;
  final Map<String, List<AudioTrack>> byGenre;
  final Map<String, List<AudioTrack>> byArtist;
  final Map<String, List<AudioTrack>> byAlbum;
  final List<String> allLanguages;
  final List<String> allStyles;
  final List<String> allGenres;
  final List<String> allArtists;
  final List<String> allAlbums;

  LibraryCategorizedData({
    required this.byLanguage,
    required this.byStyle,
    required this.byGenre,
    required this.byArtist,
    required this.byAlbum,
    required this.allLanguages,
    required this.allStyles,
    required this.allGenres,
    required this.allArtists,
    required this.allAlbums,
  });

  factory LibraryCategorizedData.empty() => LibraryCategorizedData(
    byLanguage: {},
    byStyle: {},
    byGenre: {},
    byArtist: {},
    byAlbum: {},
    allLanguages: [],
    allStyles: [],
    allGenres: [],
    allArtists: [],
    allAlbums: [],
  );
}

// ============================================================
// LIBRARY STATE
// ============================================================

class LibraryState {
  final List<AudioTrack> tracks;
  final bool isScanning;
  final int scannedCount;
  final int totalCount;
  final int foundCount;
  final String? scanMessage;
  final String? error;

  const LibraryState({
    this.tracks = const [],
    this.isScanning = false,
    this.scannedCount = 0,
    this.totalCount = 0,
    this.foundCount = 0,
    this.scanMessage,
    this.error,
  });

  bool get isEmpty => tracks.isEmpty;
  int get trackCount => tracks.length;

  LibraryState copyWith({
    List<AudioTrack>? tracks,
    bool? isScanning,
    int? scannedCount,
    int? totalCount,
    int? foundCount,
    String? scanMessage,
    String? error,
    bool clearError = false,
  }) {
    return LibraryState(
      tracks: tracks ?? this.tracks,
      isScanning: isScanning ?? this.isScanning,
      scannedCount: scannedCount ?? this.scannedCount,
      totalCount: totalCount ?? this.totalCount,
      foundCount: foundCount ?? this.foundCount,
      scanMessage: scanMessage ?? this.scanMessage,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

// ============================================================
// LIBRARY NOTIFIER
// ============================================================

class LibraryNotifier extends StateNotifier<LibraryState> {
  final MediaLibraryService _library = MediaLibraryService();
  StreamSubscription<ScanProgress>? _progressSub;

  LibraryNotifier() : super(const LibraryState()) {
    _progressSub = _library.scanProgress.listen(_onScanProgress);
  }

  void _onScanProgress(ScanProgress p) {
    state = state.copyWith(
      isScanning: true,
      scannedCount: p.processed,
      totalCount: p.total,
      foundCount: p.found,
      scanMessage: p.message,
    );
  }

  Future<void> loadLibrary() async {
    if (state.isScanning) return;
    try {
      state = state.copyWith(
        isScanning: true,
        scanMessage: 'Chargement...',
        clearError: true,
      );
      final tracks = await _library.getAllSongs();
      state = state.copyWith(
        tracks: dedupeLibraryTracks(tracks.toList()),
        isScanning: false,
        foundCount: 0,
        scanMessage: null,
        clearError: true,
      );
    } catch (e) {
      Logger.error('LibraryNotifier.loadLibrary: $e');
      state = state.copyWith(
        isScanning: false,
        foundCount: 0,
        error: e.toString(),
      );
    }
  }

  Future<void> scanMusic() async {
    if (state.isScanning) return;
    try {
      state = state.copyWith(
        isScanning: true,
        scanMessage: 'Scan en cours...',
        clearError: true,
      );
      final tracks = await _library.getAllSongs(forceRefresh: true);
      state = state.copyWith(
        tracks: dedupeLibraryTracks(tracks.toList()),
        isScanning: false,
        foundCount: 0,
        scanMessage: null,
        clearError: true,
      );
    } catch (e) {
      Logger.error('LibraryNotifier.scanMusic: $e');
      state = state.copyWith(
        isScanning: false,
        foundCount: 0,
        error: e.toString(),
      );
    }
  }

  Future<Map<String, List<dynamic>>> searchLibrary(String query) async {
    if (query.isEmpty) {
      return {
        'tracks': state.tracks,
        'playlists': [],
        'albums': [],
        'artists': [],
        'lyrics': [],
      };
    }

    final db = MudooDatabase();
    final results = await db.searchAll(query);

    return {
      'tracks': (results['tracks'] as List)
          .map((m) => AudioTrack.fromMap(m as Map<String, dynamic>))
          .toList(),
      'playlists': results['playlists'] ?? [],
      'albums': results['albums'] ?? [],
      'artists': results['artists'] ?? [],
      'lyrics': results['lyrics'] ?? [],
    };
  }

  List<AudioTrack> searchTracksSync(String query) {
    if (query.isEmpty) return state.tracks;
    final q = query.toLowerCase();
    // Utilisation de la chaîne de recherche pré-calculée pour éviter O(N) allocations et transformations
    return state.tracks.where((t) => t.searchString.contains(q)).toList();
  }


  @override
  void dispose() {
    _progressSub?.cancel();
    super.dispose();
  }
}

// ============================================================
// HELPERS
// ============================================================

/// Déduplique les pistes dont le chemin canonique est identique.
///
/// `/sdcard/...` et `/storage/emulated/0/...` désignent les mêmes fichiers
/// (lien symbolique Android) : on normalise le préfixe puis on déduplique
/// par chemin normalisé, puis par id, en conservant la première occurrence.
List<AudioTrack> dedupeLibraryTracks(List<AudioTrack> tracks) {
  String canonical(String path) {
    var p = path.replaceAll('\\', '/');
    // Alias Android du même stockage interne (liens symboliques) :
    // /sdcard, /mnt/sdcard, /storage/self/primary → /storage/emulated/0
    const aliases = ['/sdcard', '/mnt/sdcard', '/storage/self/primary'];
    for (final alias in aliases) {
      if (p == alias) return '/storage/emulated/0';
      if (p.startsWith('$alias/')) {
        return '/storage/emulated/0/${p.substring(alias.length + 1)}';
      }
    }
    return p;
  }

  final seenPaths = <String>{};
  final seenIds = <String>{};
  final result = <AudioTrack>[];
  for (final track in tracks) {
    final key = canonical(track.path);
    if (!seenPaths.add(key)) continue;
    if (!seenIds.add(track.id)) continue;
    result.add(track);
  }
  return result;
}

/// Normalizes a genre token (trims whitespace, capitalizes, maps aliases).
///
/// Uses an O(1) static lookup map for common alias translations to maximize
/// execution speed during large batch processing.
String normalizeGenreToken(String token) {
  final trimmed = token.trim();
  if (trimmed.isEmpty) return '';

  final lower = trimmed.toLowerCase();

  // Static alias lookup map to avoid redundant allocations on each invocation.
  const aliases = {
    'hiphop': 'Hip Hop',
    'hip-hop': 'Hip Hop',
    'hip hop': 'Hip Hop',
    'rnb': 'R&B',
    'r&b': 'R&B',
    'edm': 'EDM',
    'afro beat': 'Afrobeat',
  };

  final aliasValue = aliases[lower];
  if (aliasValue != null) {
    return aliasValue;
  }

  // Capitalize the first letter
  return lower[0].toUpperCase() + lower.substring(1);
}

// Pre-compiled globally cached regular expression to avoid recompilation overhead.
final RegExp _genreDelimiter = RegExp('[/,;]');

/// Splits a genre string by common separators and normalizes each token.
///
/// Deduplicates and sorts the resulting genre tokens.
List<String> splitAndNormalizeGenres(String? genreString) {
  if (genreString == null) return [];
  final trimmed = genreString.trim();
  if (trimmed.isEmpty) return [];

  final parts = trimmed.split(_genreDelimiter);
  final normalized = <String>{};

  for (final p in parts) {
    final n = normalizeGenreToken(p);
    if (n.isNotEmpty) {
      normalized.add(n);
    }
  }

  return normalized.toList()..sort();
}

/// Builds an O(1) inverted index of genres from the provided track list.
///
/// Tracks associated with each genre are sorted by their pre-computed
/// `displayTitle` property to avoid dynamic string allocation during sorting.
Map<String, List<AudioTrack>> buildGenreIndex(List<AudioTrack> tracks, {bool includeUnknown = false}) {
  final Map<String, List<AudioTrack>> genreIndex = {};

  for (final track in tracks) {
    final genres = splitAndNormalizeGenres(track.genre);
    if (genres.isEmpty) {
      if (includeUnknown) {
        genreIndex.putIfAbsent('Unknown', () => []).add(track);
      }
    } else {
      for (final g in genres) {
        genreIndex.putIfAbsent(g, () => []).add(track);
      }
    }
  }

  // Sort tracks per genre using their pre-computed displayTitle
  for (final list in genreIndex.values) {
    list.sort((a, b) => a.displayTitle.compareTo(b.displayTitle));
  }

  return genreIndex;
}

// ============================================================
// PROVIDERS
// ============================================================

final libraryProvider = StateNotifierProvider<LibraryNotifier, LibraryState>(
  (ref) => LibraryNotifier(),
);

final libraryTracksProvider = Provider<List<AudioTrack>>((ref) {
  return ref.watch(libraryProvider).tracks;
});

/// Optimized provider for categorized library data.
/// Performs single-pass categorization and memoizes results.
final libraryCategorizedProvider = Provider<LibraryCategorizedData>((ref) {
  final tracks = ref.watch(libraryTracksProvider);

  if (tracks.isEmpty) return LibraryCategorizedData.empty();

  final byLanguage = <String, List<AudioTrack>>{};
  final byStyle = <String, List<AudioTrack>>{};
  final byGenre = <String, List<AudioTrack>>{};
  final byArtist = <String, List<AudioTrack>>{};
  final byAlbum = <String, List<AudioTrack>>{};

  // Perform single-pass categorization
  for (final track in tracks) {
    // 1. Language
    final lang = AudioCategorizer.detectLanguage(track);
    if (lang != AudioCategorizer.langUnknown) {
      byLanguage.putIfAbsent(lang, () => []).add(track);
    }

    // 2. Style
    final style = AudioCategorizer.detectStyle(track);
    if (style != 'Autre') {
      byStyle.putIfAbsent(style, () => []).add(track);
    }

    // 3. Genre
    final genre = track.genre;
    if (genre != null && genre.isNotEmpty) {
      byGenre.putIfAbsent(genre, () => []).add(track);
    }

    // 4. Artist
    byArtist.putIfAbsent(track.artist, () => []).add(track);

    // 5. Album
    byAlbum.putIfAbsent(track.album, () => []).add(track);
  }

  // Sorted list of keys for UI
  final allLanguages = byLanguage.keys.toList()..sort();
  final allStyles = byStyle.keys.toList()..sort();
  final allGenres = byGenre.keys.toList()..sort();
  final allArtists = byArtist.keys.toList()..sort();
  final allAlbums = byAlbum.keys.toList()..sort();

  return LibraryCategorizedData(
    byLanguage: byLanguage,
    byStyle: byStyle,
    byGenre: byGenre,
    byArtist: byArtist,
    byAlbum: byAlbum,
    allLanguages: allLanguages,
    allStyles: allStyles,
    allGenres: allGenres,
    allArtists: allArtists,
    allAlbums: allAlbums,
  );
});

final libraryGenresProvider = Provider<List<String>>((ref) {
  return ref.watch(libraryCategorizedProvider).allGenres;
});

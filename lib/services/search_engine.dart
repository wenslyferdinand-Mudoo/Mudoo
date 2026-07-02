import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/audio_track.dart';
import '../models/playlist_model.dart';
import '../models/search_result.dart';
import '../utils/logger.dart';

/// ============================================================
/// SEARCH ENGINE — Unified instant search (debounce 150ms)
/// ============================================================
/// Covers: songs, artists, albums, genres, playlists.
/// Persists recent searches (max 8) via SharedPreferences.
/// Provides dynamic suggestions from the live library.
/// ============================================================
class SearchEngine {
  static final SearchEngine _instance = SearchEngine._internal();
  factory SearchEngine() => _instance;
  SearchEngine._internal();

  // ignore: prefer_constructors_over_static_methods
  static SearchEngine get instance => SearchEngine();

  static const _kRecentKey = 'mudoo_recent_searches';
  static const _maxRecent = 8;
  static const _sectionLimit = 10;

  List<String> _recentSearches = [];
  SharedPreferences? _prefs;
  bool _initialized = false;

  // ── Lifecycle ─────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      _prefs = await SharedPreferences.getInstance();
      _recentSearches = _prefs?.getStringList(_kRecentKey) ?? [];
      _initialized = true;
      Logger.info('SearchEngine initialized (${_recentSearches.length} recent)');
    } catch (e) {
      Logger.error('SearchEngine init error: $e');
      _initialized = true;
    }
  }

  // ── Core search ───────────────────────────────────────────

  /// Synchronous unified search — runs on the in-memory library.
  /// Returns grouped results with a max of [_sectionLimit] per group.
  /// Optimized: Single-pass iteration over library tracks.
  SearchResults search(
    String query, {
    required List<AudioTrack> tracks,
    required List<Playlist> playlists,
  }) {
    if (query.trim().isEmpty) return SearchResults.empty;

    final q = query.toLowerCase().trim();

    final songs = <AudioTrack>[];
    final artistSet = <String>{};
    final albumSet = <String>{};
    final genreSet = <String>{};

    // Single-pass optimization (O(N) vs O(4N))
    for (final t in tracks) {
      final matchesQuery = t.searchString.contains(q);

      if (matchesQuery) {
        // 1. Songs
        if (songs.length < _sectionLimit) {
          songs.add(t);
        }

        // 2. Artists
        if (artistSet.length < _sectionLimit &&
            t.artist.isNotEmpty &&
            t.artist.toLowerCase().contains(q)) {
          artistSet.add(t.artist);
        }

        // 3. Albums
        if (albumSet.length < _sectionLimit &&
            t.album.isNotEmpty &&
            t.album.toLowerCase().contains(q)) {
          albumSet.add(t.album);
        }

        // 4. Genres
        if (genreSet.length < _sectionLimit) {
          final g = t.genre;
          if (g != null && g.isNotEmpty && g.toLowerCase().contains(q)) {
            genreSet.add(g);
          }
        }
      }

      // Early exit if all sections are full
      if (songs.length >= _sectionLimit &&
          artistSet.length >= _sectionLimit &&
          albumSet.length >= _sectionLimit &&
          genreSet.length >= _sectionLimit) {
        break;
      }
    }

    // ── Playlists (Separate list, separate pass) ───────────
    final matchedPlaylists = playlists
        .where((p) => p.name.toLowerCase().contains(q))
        .take(_sectionLimit)
        .toList();

    return SearchResults(
      songs: songs,
      artists: artistSet.toList()..sort(),
      albums: albumSet.toList()..sort(),
      genres: genreSet.toList()..sort(),
      playlists: matchedPlaylists,
    );
  }

  // ── Recent searches ───────────────────────────────────────

  List<String> get recentSearches => List.unmodifiable(_recentSearches);

  Future<void> addRecentSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    _recentSearches.remove(q);
    _recentSearches.insert(0, q);
    if (_recentSearches.length > _maxRecent) {
      _recentSearches = _recentSearches.take(_maxRecent).toList();
    }
    await _prefs?.setStringList(_kRecentKey, _recentSearches);
  }

  Future<void> clearRecentSearches() async {
    _recentSearches.clear();
    await _prefs?.remove(_kRecentKey);
    Logger.info('SearchEngine: recent searches cleared');
  }

  // ── Dynamic suggestions ───────────────────────────────────

  /// Returns up to 8 smart suggestions: top genres + top artists from [tracks].
  /// Optimized: Single-pass iteration to count both genres and artists.
  List<String> dynamicSuggestions(List<AudioTrack> tracks) {
    final genreCount = <String, int>{};
    final artistCount = <String, int>{};

    // Single-pass optimization
    for (final t in tracks) {
      // 1. Count Genres
      final g = t.genre;
      if (g != null && g.isNotEmpty) {
        genreCount[g] = (genreCount[g] ?? 0) + 1;
      }

      // 2. Count Artists
      if (t.artist.isNotEmpty) {
        artistCount[t.artist] = (artistCount[t.artist] ?? 0) + 1;
      }
    }

    final topGenres = genreCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topArtists = artistCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final suggestions = <String>[];
    // 4 genres + 4 artists
    suggestions.addAll(topGenres.take(4).map((e) => e.key));
    suggestions.addAll(topArtists.take(4).map((e) => e.key));
    return suggestions.toSet().take(8).toList();
  }
}

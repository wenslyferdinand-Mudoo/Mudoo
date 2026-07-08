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
  /// Optimized with a single-pass O(N) iteration (Bolt ⚡).
  SearchResults search(
    String query, {
    required List<AudioTrack> tracks,
    required List<Playlist> playlists,
  }) {
    if (query.trim().isEmpty) return SearchResults.empty;

    final q = query.toLowerCase().trim();

    final matchedSongs = <AudioTrack>[];
    final matchedArtists = <String>{};
    final matchedAlbums = <String>{};
    final matchedGenres = <String>{};

    // Single-pass optimization over the entire library
    for (final t in tracks) {
      // Check if all limits are reached to exit early
      final allLimitsReached = matchedSongs.length >= _sectionLimit &&
          matchedArtists.length >= _sectionLimit &&
          matchedAlbums.length >= _sectionLimit &&
          matchedGenres.length >= _sectionLimit;

      if (allLimitsReached) break;

      // ── Songs ────────────────────────────────────────────────
      if (matchedSongs.length < _sectionLimit) {
        // Use pre-computed searchString for faster song matching
        if (t.searchString.contains(q)) {
          matchedSongs.add(t);
        }
      }

      // ── Artists ──────────────────────────────────────────────
      if (matchedArtists.length < _sectionLimit) {
        if (t.artist.isNotEmpty && t.artistLower.contains(q)) {
          matchedArtists.add(t.artist);
        }
      }

      // ── Albums ───────────────────────────────────────────────
      if (matchedAlbums.length < _sectionLimit) {
        if (t.album.isNotEmpty && t.albumLower.contains(q)) {
          matchedAlbums.add(t.album);
        }
      }

      // ── Genres ───────────────────────────────────────────────
      if (matchedGenres.length < _sectionLimit) {
        if (t.genre != null && t.genre!.isNotEmpty && t.genreLower.contains(q)) {
          matchedGenres.add(t.genre!);
        }
      }
    }

    // ── Playlists ────────────────────────────────────────────
    final matchedPlaylists = playlists
        .where((p) => p.name.toLowerCase().contains(q))
        .take(_sectionLimit)
        .toList();

    return SearchResults(
      songs: matchedSongs,
      artists: matchedArtists.toList()..sort(),
      albums: matchedAlbums.toList()..sort(),
      genres: matchedGenres.toList()..sort(),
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
  /// Optimized with a single-pass loop (Bolt ⚡).
  List<String> dynamicSuggestions(List<AudioTrack> tracks) {
    final genreCount = <String, int>{};
    final artistCount = <String, int>{};

    // Single-pass to collect all counts
    for (final t in tracks) {
      // Genres
      final g = t.genre;
      if (g != null && g.isNotEmpty) {
        genreCount[g] = (genreCount[g] ?? 0) + 1;
      }
      // Artists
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

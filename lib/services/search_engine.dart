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
  /// Optimized with single-pass iteration and early-exit.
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

    // ── Optimized Single-Pass Search ────────────────────────
    for (final t in tracks) {
      final songsDone = songs.length >= _sectionLimit;
      final artistsDone = artistSet.length >= _sectionLimit;
      final albumsDone = albumSet.length >= _sectionLimit;
      final genresDone = genreSet.length >= _sectionLimit;

      // Early exit if all sections are full
      if (songsDone && artistsDone && albumsDone && genresDone) break;

      // 1. Songs match (using pre-computed searchString)
      if (!songsDone && t.searchString.contains(q)) {
        songs.add(t);
      }

      // 2. Artists match (using pre-computed artistLower)
      if (!artistsDone && t.artist.isNotEmpty && t.artistLower.contains(q)) {
        artistSet.add(t.artist);
      }

      // 3. Albums match (using pre-computed albumLower)
      if (!albumsDone && t.album.isNotEmpty && t.albumLower.contains(q)) {
        albumSet.add(t.album);
      }

      // 4. Genres match (using pre-computed genreLower)
      if (!genresDone && t.genreLower.contains(q)) {
        final g = t.genre;
        if (g != null && g.isNotEmpty) {
          genreSet.add(g);
        }
      }
    }

    final artists = artistSet.toList()..sort();
    final albums = albumSet.toList()..sort();
    final genres = genreSet.toList()..sort();

    // ── Playlists ────────────────────────────────────────────
    final matchedPlaylists = playlists
        .where((p) => p.name.toLowerCase().contains(q))
        .take(_sectionLimit)
        .toList();

    return SearchResults(
      songs: songs,
      artists: artists,
      albums: albums,
      genres: genres,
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
  /// Optimized with single-pass counting.
  List<String> dynamicSuggestions(List<AudioTrack> tracks) {
    final genreCount = <String, int>{};
    final artistCount = <String, int>{};

    // Single-pass counting
    for (final t in tracks) {
      final g = t.genre;
      if (g != null && g.isNotEmpty) {
        genreCount[g] = (genreCount[g] ?? 0) + 1;
      }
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

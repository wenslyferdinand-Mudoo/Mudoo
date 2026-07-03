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
  /// Optimized for single-pass O(N) execution with early exit.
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

    for (final t in tracks) {
      // Early exit if all track-based sections have enough results
      if (songs.length >= _sectionLimit &&
          artistSet.length >= _sectionLimit &&
          albumSet.length >= _sectionLimit &&
          genreSet.length >= _sectionLimit) {
        break;
      }

      // 1. Match songs using pre-computed searchString (DisplayTitle + Artist + Album + Genre)
      // This eliminates thousands of redundant toLowerCase() calls and string allocations.
      if (songs.length < _sectionLimit && t.searchString.contains(q)) {
        songs.add(t);
      }

      // 2. Match unique artists
      if (artistSet.length < _sectionLimit &&
          t.artist.isNotEmpty &&
          t.artist.toLowerCase().contains(q)) {
        artistSet.add(t.artist);
      }

      // 3. Match unique albums
      if (albumSet.length < _sectionLimit &&
          t.album.isNotEmpty &&
          t.album.toLowerCase().contains(q)) {
        albumSet.add(t.album);
      }

      // 4. Match unique genres
      if (genreSet.length < _sectionLimit) {
        final g = t.genre;
        if (g != null && g.isNotEmpty && g.toLowerCase().contains(q)) {
          genreSet.add(g);
        }
      }
    }

    // 5. Match playlists (usually a much smaller list than tracks)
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
  /// Optimized for single-pass O(N) execution.
  List<String> dynamicSuggestions(List<AudioTrack> tracks) {
    final genreCount = <String, int>{};
    final artistCount = <String, int>{};

    // Single pass to collect counts
    for (final t in tracks) {
      final g = t.genre;
      if (g != null && g.isNotEmpty) {
        genreCount[g] = (genreCount[g] ?? 0) + 1;
      }
      if (t.artist.isNotEmpty && t.artist != 'Unknown Artist') {
        artistCount[t.artist] = (artistCount[t.artist] ?? 0) + 1;
      }
    }

    // Sort and take top items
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

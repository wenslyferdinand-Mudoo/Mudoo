import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/search_result.dart';
import '../services/search_engine.dart';
import 'library_provider.dart';
import 'playlist_provider.dart';

// ── State ─────────────────────────────────────────────────────

class SearchState {
  final String query;
  final SearchResults results;
  final List<String> recentSearches;
  final List<String> suggestions;
  final bool isSearching;

  const SearchState({
    this.query = '',
    this.results = SearchResults.empty,
    this.recentSearches = const [],
    this.suggestions = const [],
    this.isSearching = false,
  });

  SearchState copyWith({
    String? query,
    SearchResults? results,
    List<String>? recentSearches,
    List<String>? suggestions,
    bool? isSearching,
  }) => SearchState(
    query: query ?? this.query,
    results: results ?? this.results,
    recentSearches: recentSearches ?? this.recentSearches,
    suggestions: suggestions ?? this.suggestions,
    isSearching: isSearching ?? this.isSearching,
  );
}

// ── Notifier ──────────────────────────────────────────────────

class SearchNotifier extends StateNotifier<SearchState> {
  final Ref _ref;
  Timer? _debounce;

  SearchNotifier(this._ref) : super(const SearchState()) {
    _init();
  }

  Future<void> _init() async {
    await SearchEngine.instance.initialize();
    // Force canonical playlist provider instantiation NOW — otherwise its
    // first lazy read during a search would return the not-yet-loaded
    // empty state and playlist results would silently vanish.
    _ref.read(playlistProvider);
    final tracks = _ref.read(libraryProvider).tracks;
    state = state.copyWith(
      recentSearches: SearchEngine.instance.recentSearches,
      suggestions: SearchEngine.instance.dynamicSuggestions(tracks),
    );
  }

  // ── Query ─────────────────────────────────────────────────

  void onQueryChanged(String query) {
    state = state.copyWith(query: query, isSearching: query.isNotEmpty);
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      state = state.copyWith(results: SearchResults.empty, isSearching: false);
      return;
    }
    _debounce = Timer(
      const Duration(milliseconds: 150),
      () => _runSearch(query),
    );
  }

  void _runSearch(String query) {
    final tracks = _ref.read(libraryProvider).tracks;
    // Canonical source: the SQLite-backed playlist provider — never the
    // legacy SharedPreferences duplicate (which made playlist search
    // return stale or empty results).
    final playlists = _ref.read(playlistProvider);
    final results = SearchEngine.instance.search(
      query,
      tracks: tracks,
      playlists: playlists,
    );
    state = state.copyWith(results: results, isSearching: false);
  }

  // ── Recent searches ───────────────────────────────────────

  Future<void> commitSearch(String query) async {
    if (query.trim().isEmpty) return;
    await SearchEngine.instance.addRecentSearch(query);
    state = state.copyWith(
      recentSearches: SearchEngine.instance.recentSearches,
    );
  }

  Future<void> clearRecent() async {
    await SearchEngine.instance.clearRecentSearches();
    state = state.copyWith(recentSearches: []);
  }

  void applyRecentQuery(String query) {
    onQueryChanged(query);
  }

  // ── Suggestions refresh ───────────────────────────────────

  void refreshSuggestions() {
    final tracks = _ref.read(libraryProvider).tracks;
    state = state.copyWith(
      suggestions: SearchEngine.instance.dynamicSuggestions(tracks),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

// ── Providers ─────────────────────────────────────────────────

final searchProvider = StateNotifierProvider<SearchNotifier, SearchState>((
  ref,
) {
  return SearchNotifier(ref);
});

// cspell:disable
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../localization/app_localizations.dart';
import '../../models/audio_track.dart';
import '../../providers/library_provider.dart';
import '../../providers/search_provider.dart';
import '../../services/search_engine.dart';
import '../../core/services/haptic_service.dart';
import '../../ui/navigation/playback_navigation.dart';
import '../../ui/screens/playlist_detail_screen.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';

/// ============================================
/// SEARCH SCREEN — MUDOO
/// ============================================
/// Instant search (debounce 150ms) across:
///   Songs · Artists · Albums · Genres · Playlists
/// Features: Recent searches (persisted) + dynamic suggestions

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // Preload playlists for search
    SearchNotifier.preloadPlaylists();
    // Refresh suggestions from current library
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(searchProvider.notifier).refreshSuggestions();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    ref.read(searchProvider.notifier).onQueryChanged(value);
  }

  void _applyQuery(String query) {
    _controller.text = query;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: query.length),
    );
    ref.read(searchProvider.notifier).onQueryChanged(query);
  }

  void _clearQuery() {
    _controller.clear();
    ref.read(searchProvider.notifier).onQueryChanged('');
    _focusNode.requestFocus();
  }

  void _commitAndPlay(AudioTrack track) {
    final query = _controller.text.trim();
    if (query.isNotEmpty) {
      ref.read(searchProvider.notifier).commitSearch(query);
    }
    HapticService().tap();
    final libState = ref.read(libraryProvider);
    PlaybackNavigation.playAndOpenNowPlaying(context, track, libState.tracks);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final search = ref.watch(searchProvider);

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(l10n, search.query),
            Expanded(
              child: search.query.isEmpty
                  ? _buildEmptyState(l10n, search)
                  : _buildResults(l10n, search),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────

  Widget _buildHeader(AppLocalizations l10n, String query) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            color: context.adaptiveTextOnSurface,
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              autofocus: true,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: context.adaptiveText),
              textInputAction: TextInputAction.search,
              onChanged: _onQueryChanged,
              onSubmitted: (v) {
                if (v.trim().isNotEmpty) {
                  ref.read(searchProvider.notifier).commitSearch(v);
                }
              },
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: context.adaptiveMutedText,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: MudooTheme.accent,
                ),
                suffixIcon: query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        color: context.adaptiveMutedText,
                        onPressed: _clearQuery,
                      )
                    : null,
                filled: true,
                fillColor: context.adaptiveSurface,
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                  borderSide: const BorderSide(
                    color: MudooTheme.accent,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Empty state (recent + suggestions) ───────────────────

  Widget _buildEmptyState(AppLocalizations l10n, SearchState search) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Recent searches
          if (search.recentSearches.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.recentSearches,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: context.adaptiveText,
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(searchProvider.notifier).clearRecent(),
                  child: Text(
                    l10n.clearRecentSearches,
                    style: const TextStyle(
                      color: MudooTheme.accent,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: MudooTheme.spaceSm),
            Wrap(
              spacing: MudooTheme.spaceSm,
              runSpacing: MudooTheme.spaceSm,
              children: search.recentSearches.map((q) {
                return InputChip(
                  label: Text(q),
                  avatar: const Icon(Icons.history_rounded, size: 16),
                  backgroundColor: context.adaptiveSurface,
                  labelStyle: TextStyle(color: context.adaptiveTextOnSurface),
                  onPressed: () => _applyQuery(q),
                  onDeleted: () async {
                    await SearchEngine.instance.clearRecentSearches();
                    ref.read(searchProvider.notifier).clearRecent();
                  },
                );
              }).toList(),
            ),
            const SizedBox(
              height: MudooTheme.spaceLg,
            ), // ignore: prefer_const_constructors
          ],

          // Dynamic suggestions from library
          if (search.suggestions.isNotEmpty) ...[
            Text(
              l10n.suggestions,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: context.adaptiveText,
              ),
            ),
            const SizedBox(height: MudooTheme.spaceSm),
            Wrap(
              spacing: MudooTheme.spaceSm,
              runSpacing: MudooTheme.spaceSm,
              children: search.suggestions.map((s) {
                return ActionChip(
                  label: Text(s),
                  backgroundColor: context.adaptiveSurface,
                  labelStyle: TextStyle(color: context.adaptiveTextOnSurface),
                  onPressed: () => _applyQuery(s),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  // ── Grouped results ───────────────────────────────────────

  Widget _buildResults(AppLocalizations l10n, SearchState search) {
    if (search.isSearching) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(MudooTheme.accent),
          strokeWidth: 2,
        ),
      );
    }

    if (search.results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 64,
              color: context.adaptiveMutedText,
            ),
            const SizedBox(height: MudooTheme.spaceMd),
            Text(
              l10n.noResults,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: context.adaptiveMutedText,
              ),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
      children: [
        // Songs
        if (search.results.songs.isNotEmpty) ...[
          _sectionHeader(l10n.tracks, Icons.music_note_rounded),
          ...search.results.songs.map((t) => _songTile(t)),
        ],
        // Artists
        if (search.results.artists.isNotEmpty) ...[
          _sectionHeader(l10n.tabArtists, Icons.person_rounded),
          ...search.results.artists.map(
            (a) => _chipResultTile(
              label: a,
              icon: Icons.person_rounded,
              onTap: () => _applyQuery(a),
            ),
          ),
        ],
        // Albums
        if (search.results.albums.isNotEmpty) ...[
          _sectionHeader(l10n.tabAlbums, Icons.album_rounded),
          ...search.results.albums.map(
            (al) => _chipResultTile(
              label: al,
              icon: Icons.album_rounded,
              onTap: () => _applyQuery(al),
            ),
          ),
        ],
        // Genres
        if (search.results.genres.isNotEmpty) ...[
          _sectionHeader(l10n.tabGenres, Icons.category_rounded),
          Padding(
            padding: const EdgeInsets.only(bottom: MudooTheme.spaceMd),
            child: Wrap(
              spacing: MudooTheme.spaceSm,
              runSpacing: MudooTheme.spaceSm,
              children: search.results.genres.map((g) {
                return ActionChip(
                  label: Text(g),
                  backgroundColor: MudooTheme.accent.withValues(alpha: 0.12),
                  labelStyle: const TextStyle(color: MudooTheme.accent),
                  onPressed: () => _applyQuery(g),
                );
              }).toList(),
            ),
          ),
        ],
        // Playlists
        if (search.results.playlists.isNotEmpty) ...[
          _sectionHeader(l10n.playlists, Icons.queue_music_rounded),
          ...search.results.playlists.map(
            (p) => _chipResultTile(
              label: p.name,
              icon: Icons.queue_music_rounded,
              onTap: () {
                HapticService().tap();
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => PlaylistDetailScreen(
                      title: p.name,
                      icon: Icons.queue_music_rounded,
                      color: MudooTheme.accent,
                      tracks: p.tracks,
                      userPlaylist: p,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _sectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: MudooTheme.spaceMd, bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: MudooTheme.accent),
          const SizedBox(width: 6),
          Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: MudooTheme.accent,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _songTile(AudioTrack t) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 2),
      leading: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          gradient: MudooTheme.accentGradient,
          borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
        ),
        child: Icon(
          Icons.music_note_rounded,
          color: context.adaptiveText,
          size: 20,
        ),
      ),
      title: Text(
        t.displayTitle,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: context.adaptiveText,
          fontWeight: FontWeight.w500,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${t.artist}${t.album.isNotEmpty ? ' · ${t.album}' : ''}',
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: context.adaptiveMutedText),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: t.genre != null && t.genre!.isNotEmpty
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: MudooTheme.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
              ),
              child: Text(
                t.genre!,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: MudooTheme.accent),
              ),
            )
          : null,
      onTap: () => _commitAndPlay(t),
    );
  }

  Widget _chipResultTile({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 2),
      leading: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: context.adaptiveSurface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
        ),
        child: Icon(icon, color: context.adaptiveMutedText, size: 20),
      ),
      title: Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: context.adaptiveText,
          fontWeight: FontWeight.w500,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(
        Icons.arrow_forward_ios_rounded,
        size: 14,
        color: context.adaptiveMutedText,
      ),
      onTap: onTap,
    );
  }
}

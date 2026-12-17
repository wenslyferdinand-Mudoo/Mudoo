// cspell:disable
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../localization/app_localizations.dart';
import '../../models/audio_track.dart';
import '../../providers/library_provider.dart';
import '../../services/audio_library_manager.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';
import 'futurist_now_playing_screen.dart';

/// ============================================
/// SEARCH SCREEN - MUDOO
/// ============================================
/// Recherche intelligente avec filtres genre/langue
/// Résultats live depuis la bibliothèque

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'all';
  Map<String, List<dynamic>> _results = {
    'tracks': [],
    'playlists': [],
    'albums': [],
    'artists': [],
    'lyrics': [],
  };
  bool _isSearching = false;

  static const List<String> _suggestions = [
    'Compas',
    'Zouk',
    'Gospel',
    'Rap',
    'R&B',
    'Afrobeat',
    'Jazz',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchQuery = '';
        _results = {
          'tracks': [],
          'playlists': [],
          'albums': [],
          'artists': [],
          'lyrics': [],
        };
      });
      return;
    }

    setState(() {
      _searchQuery = query;
      _isSearching = true;
    });

    try {
      final results = await ref.read(libraryProvider.notifier).searchLibrary(query);
      if (mounted) {
        setState(() {
          _results = results;
          _isSearching = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  void _playTrack(AudioTrack track) {
    final libState = ref.read(libraryProvider);
    AudioLibraryManager().playTrack(track, queue: libState.tracks);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NowPlayingScreen(
          song: {'title': track.displayTitle, 'artist': track.artist},
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchHeader(l10n),
            _buildFilterChips(),
            Expanded(
              child: _searchQuery.isEmpty
                  ? _buildSuggestionsSection()
                  : _buildResultsSection(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchHeader(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            color: context.adaptiveTextOnSurface,
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: TextField(
              controller: _searchController,
              autofocus: true,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: context.adaptiveText),
              decoration: InputDecoration(
                hintText: 'Rechercher musique, artiste, album...',
                hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: context.adaptiveMutedText,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: MudooTheme.accent,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        color: context.adaptiveMutedText,
                        onPressed: () => setState(() {
                          _searchController.clear();
                          _searchQuery = '';
                          _results = {
                            'tracks': [],
                            'playlists': [],
                            'albums': [],
                            'artists': [],
                            'lyrics': [],
                          };
                        }),
                      )
                    : null,
                filled: true,
                fillColor: context.adaptiveSurface,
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
              onChanged: _performSearch,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final filters = [
      {'key': 'all', 'label': 'Tout', 'icon': Icons.all_inclusive_rounded},
      {'key': 'track', 'label': 'Chansons', 'icon': Icons.music_note_rounded},
      {'key': 'artist', 'label': 'Artistes', 'icon': Icons.person_rounded},
      {'key': 'album', 'label': 'Albums', 'icon': Icons.album_rounded},
      {'key': 'playlist', 'label': 'Playlists', 'icon': Icons.playlist_play_rounded},
      {'key': 'lyrics', 'label': 'Paroles', 'icon': Icons.lyrics_rounded},
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: filters.map((f) {
            final sel = _selectedFilter == f['key'];
            return Padding(
              padding: const EdgeInsets.only(right: MudooTheme.spaceSm),
              child: FilterChip(
                selected: sel,
                label: Text(f['label'] as String),
                avatar: Icon(
                  f['icon'] as IconData,
                  size: 18,
                  color: sel
                      ? context.adaptiveText
                      : context.adaptiveTextOnSurface,
                ),
                selectedColor: MudooTheme.accent,
                backgroundColor: context.adaptiveSurface,
                checkmarkColor: context.adaptiveText,
                labelStyle: TextStyle(
                  color: sel
                      ? context.adaptiveText
                      : context.adaptiveTextOnSurface,
                ),
                onSelected: (_) =>
                    setState(() => _selectedFilter = f['key'] as String),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSuggestionsSection() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Suggestions',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: context.adaptiveText,
            ),
          ),
          const SizedBox(height: MudooTheme.spaceMd),
          Wrap(
            spacing: MudooTheme.spaceSm,
            runSpacing: MudooTheme.spaceSm,
            children: _suggestions.map((s) {
              return ActionChip(
                label: Text(s),
                backgroundColor: context.adaptiveSurface,
                labelStyle: TextStyle(color: context.adaptiveTextOnSurface),
                onPressed: () {
                  _searchController.text = s;
                  _performSearch(s);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsSection() {
    if (_isSearching) {
      return const Center(child: CircularProgressIndicator(color: MudooTheme.accent));
    }

    final tracks = (_results['tracks'] as List<dynamic>).cast<AudioTrack>();
    final playlists = _results['playlists'] as List<dynamic>;
    final albums = _results['albums'] as List<dynamic>;
    final artists = _results['artists'] as List<dynamic>;
    final lyrics = _results['lyrics'] as List<dynamic>;

    final hasResults = tracks.isNotEmpty ||
        playlists.isNotEmpty ||
        albums.isNotEmpty ||
        artists.isNotEmpty ||
        lyrics.isNotEmpty;

    if (!hasResults) {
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
              'Aucun résultat pour "$_searchQuery"',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: context.adaptiveMutedText,
              ),
            ),
            const SizedBox(height: MudooTheme.spaceSm),
            Text(
              "Essayez avec d'autres mots-clés",
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
        if (artists.isNotEmpty && (_selectedFilter == 'all' || _selectedFilter == 'artist')) ...[
          _buildSectionHeader('Artistes'),
          ...artists.map((a) => ListTile(
                leading: CircleAvatar(
                  backgroundColor: MudooTheme.accent.withValues(alpha: 0.2),
                  child: const Icon(Icons.person_rounded, color: MudooTheme.accent),
                ),
                title: Text((a['name'] ?? 'Inconnu') as String, style: TextStyle(color: context.adaptiveText)),
                onTap: () {}, // Navigate to artist profile
              )),
        ],
        if (albums.isNotEmpty && (_selectedFilter == 'all' || _selectedFilter == 'album')) ...[
          _buildSectionHeader('Albums'),
          ...albums.map((a) => ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: context.adaptiveSurface,
                    borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
                  ),
                  child: const Icon(Icons.album_rounded, color: MudooTheme.accent),
                ),
                title: Text((a['name'] ?? 'Inconnu') as String, style: TextStyle(color: context.adaptiveText)),
                subtitle: Text((a['artist'] ?? '') as String, style: TextStyle(color: context.adaptiveMutedText)),
                onTap: () {}, // Navigate to album details
              )),
        ],
        if (playlists.isNotEmpty && (_selectedFilter == 'all' || _selectedFilter == 'playlist')) ...[
          _buildSectionHeader('Playlists'),
          ...playlists.map((p) => ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: MudooTheme.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
                  ),
                  child: const Icon(Icons.playlist_play_rounded, color: MudooTheme.accent),
                ),
                title: Text((p['name'] ?? 'Sans titre') as String, style: TextStyle(color: context.adaptiveText)),
                subtitle: Text('${p['track_count'] ?? 0} titres',
                    style: TextStyle(color: context.adaptiveMutedText)),
                onTap: () {}, // Navigate to playlist
              )),
        ],
        if (tracks.isNotEmpty && (_selectedFilter == 'all' || _selectedFilter == 'track')) ...[
          _buildSectionHeader('Chansons'),
          ...tracks.map((t) => ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: MudooTheme.accentGradient,
                    borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
                  ),
                  child: Icon(Icons.music_note_rounded, color: context.adaptiveText),
                ),
                title: Text(t.displayTitle,
                    style: TextStyle(color: context.adaptiveText, fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                subtitle: Text('${t.artist} • ${t.album}',
                    style: TextStyle(color: context.adaptiveMutedText),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                onTap: () => _playTrack(t),
              )),
        ],
        if (lyrics.isNotEmpty && (_selectedFilter == 'all' || _selectedFilter == 'lyrics')) ...[
          _buildSectionHeader('Paroles'),
          ...lyrics.map((l) => ListTile(
                leading: const Icon(Icons.lyrics_rounded, color: MudooTheme.accent),
                title: Text((l['title'] ?? 'Titre inconnu') as String,
                    style: TextStyle(color: context.adaptiveText)),
                subtitle: Text((l['artist'] ?? 'Artiste inconnu') as String,
                    style: TextStyle(color: context.adaptiveMutedText)),
                onTap: () {}, // Navigate to lyrics view
              )),
        ],
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MudooTheme.spaceMd),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: MudooTheme.accent,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
      ),
    );
  }
}

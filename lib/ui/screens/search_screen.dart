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

  List<AudioTrack> _getResults() {
    final notifier = ref.read(libraryProvider.notifier);
    final all = notifier.searchTracks(_searchQuery);
    switch (_selectedFilter) {
      case 'genre':
        return all.where((t) => (t.genre ?? '').isNotEmpty).toList();
      case 'language':
        return all
            .where((t) => notifier.detectLanguage(t) != 'Non détecté')
            .toList();
      default:
        return all;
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
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final filters = [
      {'key': 'all', 'label': 'Tout', 'icon': Icons.all_inclusive_rounded},
      {'key': 'genre', 'label': 'Genre', 'icon': Icons.category_rounded},
      {'key': 'language', 'label': 'Langue', 'icon': Icons.language_rounded},
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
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
                onPressed: () => setState(() {
                  _searchController.text = s;
                  _searchQuery = s;
                }),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsSection() {
    final results = _getResults();

    if (results.isEmpty) {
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

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
      itemCount: results.length,
      itemBuilder: (_, i) {
        final t = results[i];
        return ListTile(
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: MudooTheme.accentGradient,
              borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
            ),
            child: Icon(Icons.music_note_rounded, color: context.adaptiveText),
          ),
          title: Text(
            t.displayTitle,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: context.adaptiveText,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${t.artist}${t.album.isNotEmpty ? ' • ${t.album}' : ''}',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.adaptiveMutedText),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: t.genre != null && t.genre!.isNotEmpty
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: MudooTheme.accent.withValues(alpha: 0.15),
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
          onTap: () => _playTrack(t),
        );
      },
    );
  }
}

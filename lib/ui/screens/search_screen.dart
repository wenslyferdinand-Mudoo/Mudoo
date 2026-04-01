import 'package:flutter/material.dart';
import '../../localization/app_localizations.dart';
import '../../ui/theme/app_theme.dart';

/// ============================================
/// SEARCH SCREEN - MUDOO
/// ============================================
/// Recherche intelligente avec filtres genre/langue
/// Résultats live et suggestions

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'all'; // all, genre, language

  final List<String> _recentSearches = [];
  final List<String> _suggestions = [
    'Compas',
    'Zouk',
    'Gospel',
    'Rap',
    'R&B',
    'Techno',
    'Afro',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: MudooTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Search header
            _buildSearchHeader(l10n),

            // Filter chips
            _buildFilterChips(),

            // Results or suggestions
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
            color: MudooTheme.onSurface,
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: TextField(
              controller: _searchController,
              autofocus: true,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: MudooTheme.onBackground),
              decoration: InputDecoration(
                hintText: 'Rechercher musique, artiste, album...',
                hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: MudooTheme.onSurfaceMuted,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: MudooTheme.accent,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        color: MudooTheme.onSurfaceMuted,
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: MudooTheme.surface,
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
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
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
        children: filters.map((filter) {
          final isSelected = _selectedFilter == filter['key'];
          return Padding(
            padding: const EdgeInsets.only(right: MudooTheme.spaceSm),
            child: FilterChip(
              selected: isSelected,
              label: Text(filter['label'] as String),
              avatar: Icon(
                filter['icon'] as IconData,
                size: 18,
                color: isSelected
                    ? MudooTheme.onBackground
                    : MudooTheme.onSurface,
              ),
              selectedColor: MudooTheme.accent,
              backgroundColor: MudooTheme.surface,
              checkmarkColor: MudooTheme.onBackground,
              labelStyle: TextStyle(
                color: isSelected
                    ? MudooTheme.onBackground
                    : MudooTheme.onSurface,
              ),
              onSelected: (selected) {
                setState(() {
                  _selectedFilter = filter['key'] as String;
                });
              },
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
          if (_recentSearches.isNotEmpty) ...[
            Text(
              'Recherches récentes',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: MudooTheme.onBackground,
              ),
            ),
            const SizedBox(height: MudooTheme.spaceMd),
            ..._recentSearches.map((search) => _buildRecentSearchItem(search)),
            const SizedBox(height: MudooTheme.spaceLg),
          ],
          Text(
            'Suggestions',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: MudooTheme.onBackground,
            ),
          ),
          const SizedBox(height: MudooTheme.spaceMd),
          Wrap(
            spacing: MudooTheme.spaceSm,
            runSpacing: MudooTheme.spaceSm,
            children: _suggestions.map((suggestion) {
              return ActionChip(
                label: Text(suggestion),
                backgroundColor: MudooTheme.surface,
                labelStyle: const TextStyle(color: MudooTheme.onSurface),
                onPressed: () {
                  setState(() {
                    _searchController.text = suggestion;
                    _searchQuery = suggestion;
                  });
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentSearchItem(String search) {
    return ListTile(
      leading: const Icon(
        Icons.history_rounded,
        color: MudooTheme.onSurfaceMuted,
      ),
      title: Text(
        search,
        style: Theme.of(
          context,
        ).textTheme.bodyLarge?.copyWith(color: MudooTheme.onSurface),
      ),
      trailing: IconButton(
        icon: const Icon(Icons.north_west_rounded),
        color: MudooTheme.accent,
        onPressed: () {
          setState(() {
            _searchController.text = search;
            _searchQuery = search;
          });
        },
      ),
      onTap: () {
        setState(() {
          _searchController.text = search;
          _searchQuery = search;
        });
      },
    );
  }

  Widget _buildResultsSection() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 64,
            color: MudooTheme.onSurfaceMuted,
          ),
          const SizedBox(height: MudooTheme.spaceMd),
          Text(
            'Aucun résultat pour "$_searchQuery"',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: MudooTheme.onSurfaceMuted),
          ),
          const SizedBox(height: MudooTheme.spaceSm),
          Text(
            'Essayez avec d\'autres mots-clés',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: MudooTheme.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}

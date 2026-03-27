import 'package:flutter/material.dart';
import '../../localization/app_localizations.dart';
import '../../ui/theme/app_theme.dart';

/// ============================================
/// LIBRARY SCREEN - MUDOO
/// ============================================
/// Bibliothèque complète avec onglets:
/// Toutes | Par langue | Par genre | Artistes | Albums

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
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
            // Header
            _buildHeader(l10n),

            // Onglets
            _buildTabBar(l10n),

            // Contenu
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildAllTab(),
                  _buildByLanguageTab(),
                  _buildByGenreTab(),
                  _buildArtistsTab(),
                  _buildAlbumsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            l10n.library,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: MudooTheme.onBackground,
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: Icon(
                  _isSearching ? Icons.close_rounded : Icons.search_rounded,
                ),
                color: MudooTheme.onSurface,
                onPressed: () {
                  setState(() {
                    _isSearching = !_isSearching;
                    if (!_isSearching) {
                      _searchQuery = '';
                    }
                  });
                },
              ),
              IconButton(
                icon: const Icon(Icons.sort_rounded),
                color: MudooTheme.onSurface,
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(AppLocalizations l10n) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
      decoration: BoxDecoration(
        color: MudooTheme.surface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          gradient: MudooTheme.accentGradient,
          borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.bold,
        ),
        unselectedLabelStyle: Theme.of(context).textTheme.labelLarge,
        labelColor: MudooTheme.onBackground,
        unselectedLabelColor: MudooTheme.onSurfaceMuted,
        dividerColor: Colors.transparent,
        tabs: [
          Tab(text: l10n.home), // Toutes
          const Tab(text: 'Langue'),
          const Tab(text: 'Genre'),
          const Tab(text: 'Artistes'),
          const Tab(text: 'Albums'),
        ],
      ),
    );
  }

  Widget _buildAllTab() {
    if (_isSearching) {
      return _buildSearchField();
    }
    return _buildEmptyState(
      icon: Icons.library_music_rounded,
      message: 'Votre bibliothèque est vide',
      subMessage: 'Scannez vos fichiers audio pour commencer',
    );
  }

  Widget _buildByLanguageTab() {
    return _buildEmptyState(
      icon: Icons.language_rounded,
      message: 'Aucune musique classée par langue',
      subMessage: 'Les musiques seront organisées automatiquement',
    );
  }

  Widget _buildByGenreTab() {
    return _buildEmptyState(
      icon: Icons.category_rounded,
      message: 'Aucun genre détecté',
      subMessage: 'Les genres seront extraits des métadonnées',
    );
  }

  Widget _buildArtistsTab() {
    return _buildEmptyState(
      icon: Icons.person_rounded,
      message: 'Aucun artiste trouvé',
      subMessage: 'Les artistes seront listés ici',
    );
  }

  Widget _buildAlbumsTab() {
    return _buildEmptyState(
      icon: Icons.album_rounded,
      message: 'Aucun album détecté',
      subMessage: 'Les albums seront organisés par artiste',
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      child: TextField(
        autofocus: true,
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: InputDecoration(
          hintText: 'Rechercher une musique, artiste...',
          hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: MudooTheme.onSurfaceMuted,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: MudooTheme.onSurfaceMuted,
          ),
          filled: true,
          fillColor: MudooTheme.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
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
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String message,
    required String subMessage,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: MudooTheme.onSurfaceMuted,
          ),
          const SizedBox(height: MudooTheme.spaceMd),
          Text(
            message,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: MudooTheme.onSurface,
            ),
          ),
          const SizedBox(height: MudooTheme.spaceSm),
          Text(
            subMessage,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: MudooTheme.onSurfaceMuted,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

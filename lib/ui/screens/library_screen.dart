// cspell:disable
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/play_history_service.dart';
import '../../localization/app_localizations.dart';
import '../../models/audio_track.dart';
import '../../models/track_entity.dart';
import '../../models/audio_model.dart' show Song;
import '../../providers/library_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../features/playlist/services/playlist_service.dart';
import '../../services/audio_library_manager.dart';
import '../../services/unified_audio_service.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';
import '../widgets/common/playing_indicator.dart';
import 'edit_track_screen.dart';
import 'futurist_now_playing_screen.dart';

/// ============================================
/// LIBRARY SCREEN - MUDOO
/// ============================================
/// Bibliothèque complète avec onglets:
/// Toutes | Par langue | Par genre | Artistes | Albums

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _sortBy = 'title';
  int _selectedFilterIndex = 0;

  // Catégories de filtres horizontaux (style plat Mudoo-Web)
  static const List<String> _filterCategories = [
    'Tout',
    'Langue',
    'Style',
    'Genre',
    'Artiste',
    'Album',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _tabController.addListener(_onTabChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(libraryProvider.notifier).loadLibrary();
    });
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) {
      HapticService().light();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final libState = ref.watch(libraryProvider);
    final notifier = ref.read(libraryProvider.notifier);

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      extendBodyBehindAppBar: true,
      body: SafeArea(
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(
              child: _buildFuturisticHeader(l10n, libState, notifier),
            ),
            SliverToBoxAdapter(child: _buildSearchBar(l10n)),
            SliverToBoxAdapter(child: _buildHorizontalCategories(libState)),
            if (libState.isScanning)
              SliverToBoxAdapter(child: _buildScanBanner(libState)),
          ],
          body: _buildContent(libState, notifier),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // HEADER FUTURISTE AVEC GLASSMORPHISM
  // ═══════════════════════════════════════════════════════════

  Widget _buildFuturisticHeader(
    AppLocalizations l10n,
    LibraryState libState,
    LibraryNotifier notifier,
  ) {
    final categorized = ref.watch(libraryCategorizedProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MudooTheme.spaceMd,
        MudooTheme.spaceMd,
        4,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.library,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: context.adaptiveText,
                    letterSpacing: -0.5,
                  ),
                ),
                if (libState.trackCount > 0)
                  Text(
                    '${libState.trackCount} morceaux • ${categorized.allLanguages.length} langues',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: context.adaptiveMutedText,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.sort_rounded),
            color: context.adaptiveMutedText,
            onPressed: () {
              HapticService().tap();
              _showSortMenu();
            },
            tooltip: 'Trier',
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            color: context.adaptiveMutedText,
            onPressed: () {
              HapticService().action();
              ref.read(libraryProvider.notifier).scanMusic();
            },
            tooltip: l10n.rescan,
          ),
        ],
      ),
    );
  }

  // SEARCH BAR AVEC GLASSMORPHISM
  // ═══════════════════════════════════════════════════════════

  Widget _buildSearchBar(AppLocalizations l10n) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceSm,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(color: context.adaptiveOutline),
      ),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            color: context.adaptiveMutedText,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v),
              style: TextStyle(color: context.adaptiveText, fontSize: 15),
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                hintStyle: TextStyle(
                  color: context.adaptiveMutedText,
                  fontSize: 15,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () {
                HapticService().tap();
                _searchCtrl.clear();
                setState(() => _searchQuery = '');
              },
              child: Icon(
                Icons.close_rounded,
                color: context.adaptiveMutedText,
                size: 18,
              ),
            ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // CATÉGORIES HORIZONTALES (DÉFILEMENT DROITE → GAUCHE)
  // ═══════════════════════════════════════════════════════════

  Widget _buildHorizontalCategories(LibraryState libState) {
    return Container(
      margin: const EdgeInsets.only(top: MudooTheme.spaceSm),
      height: 46,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context.adaptiveOutline.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
        itemCount: _filterCategories.length,
        itemBuilder: (context, index) {
          final isSelected = _selectedFilterIndex == index;
          return GestureDetector(
            onTap: () {
              HapticService().tap();
              setState(() {
                _selectedFilterIndex = index;
              });
              _tabController.animateTo(index);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: isSelected
                    ? MudooTheme.accent.withValues(alpha: 0.1)
                    : Colors.transparent,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(MudooTheme.radiusMd),
                ),
                border: Border(
                  bottom: BorderSide(
                    color: isSelected ? MudooTheme.accent : Colors.transparent,
                    width: 2,
                  ),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                _filterCategories[index],
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: isSelected
                      ? MudooTheme.accent
                      : context.adaptiveMutedText,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // SCAN BANNER FUTURISTE
  // ═══════════════════════════════════════════════════════════

  Widget _buildScanBanner(LibraryState s) {
    final pct = s.totalCount > 0 ? s.scannedCount / s.totalCount : 0.0;

    return Container(
      margin: const EdgeInsets.fromLTRB(
        MudooTheme.spaceMd,
        MudooTheme.spaceSm,
        MudooTheme.spaceMd,
        MudooTheme.spaceSm,
      ),
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        border: Border.all(color: context.adaptiveOutline, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: MudooTheme.accent,
                  borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                ),
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.scanMessage ?? 'Analyse musicale...',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (s.totalCount > 0)
                      Text(
                        '${s.scannedCount}/${s.totalCount} fichiers • ${s.foundCount} trouvés',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: context.adaptiveMutedText,
                        ),
                      ),
                  ],
                ),
              ),
              if (pct > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: MudooTheme.accent,
                    borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                  ),
                  child: Text(
                    '${(pct * 100).toInt()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          if (pct > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: pct,
                backgroundColor: context.adaptiveSurface,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  MudooTheme.accent,
                ),
                minHeight: 6,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // CONTENU PRINCIPAL
  // ═══════════════════════════════════════════════════════════

  Widget _buildContent(LibraryState libState, LibraryNotifier notifier) {
    if (libState.isEmpty && !libState.isScanning) {
      return _buildEmptyState(
        icon: Icons.library_music_rounded,
        message: AppLocalizations.of(context).emptyLibrary,
        subMessage: AppLocalizations.of(context).emptyLibraryRescan,
      );
    }

    final categorized = ref.watch(libraryCategorizedProvider);

    return TabBarView(
      controller: _tabController,
      children: [
        _buildAllTab(libState),
        _buildLanguageTab(libState, categorized),
        _buildStyleTab(libState, categorized),
        _buildGenreTab(libState, categorized),
        _buildArtistsTab(libState, categorized),
        _buildAlbumsTab(libState, categorized),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ONGLET: LANGUE (NOUVEAUTÉ PRINCIPALE)
  // ═══════════════════════════════════════════════════════════

  Widget _buildLanguageTab(
    LibraryState libState,
    LibraryCategorizedData categorized,
  ) {
    final languages = categorized.allLanguages;

    if (languages.isEmpty) {
      return _buildEmptyState(
        icon: Icons.language_rounded,
        message: 'Aucune langue détectée',
        subMessage: 'Scannez votre bibliothèque pour détecter les langues',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      itemCount: languages.length,
      itemBuilder: (_, i) {
        final language = languages[i];
        final tracks = categorized.byLanguage[language] ?? [];
        final color = _getLanguageColor(language);

        return Container(
          margin: const EdgeInsets.only(bottom: MudooTheme.spaceSm),
          decoration: BoxDecoration(
            color: context.adaptiveSurface,
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            border: Border.all(color: context.adaptiveOutline),
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                ),
                child: Center(
                  child: Text(
                    _initials(language),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              title: Text(
                language,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: context.adaptiveText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                '${tracks.length} morceau${tracks.length != 1 ? 'x' : ''}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: context.adaptiveMutedText,
                ),
              ),
              trailing: Icon(Icons.play_arrow_rounded, color: color, size: 22),
              onTap: () {
                HapticService().tap();
                _showLanguageTracks(language, tracks);
              },
            ),
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ONGLET: STYLE
  // ═══════════════════════════════════════════════════════════

  Widget _buildStyleTab(
    LibraryState libState,
    LibraryCategorizedData categorized,
  ) {
    final styles = categorized.allStyles;

    if (styles.isEmpty) {
      return _buildEmptyState(
        icon: Icons.style_rounded,
        message: 'Aucun style détecté',
        subMessage: 'Les styles seront détectés automatiquement',
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: MudooTheme.spaceSm,
        mainAxisSpacing: MudooTheme.spaceSm,
        childAspectRatio: 1.6,
      ),
      itemCount: styles.length,
      itemBuilder: (_, i) {
        final style = styles[i];
        final tracks = categorized.byStyle[style] ?? [];
        final color = _getStyleColor(style);

        return GestureDetector(
          onTap: () {
            HapticService().tap();
            _showStyleTracks(style, tracks);
          },
          child: Container(
            decoration: BoxDecoration(
              color: context.adaptiveSurface,
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              border: Border.all(color: context.adaptiveOutline),
            ),
            padding: const EdgeInsets.all(MudooTheme.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      _initials(style),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  style,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: context.adaptiveText,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${tracks.length} morceaux',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.adaptiveMutedText,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── TABS ──────────────────────────────────────────────────

  Widget _buildAllTab(LibraryState libState) {
    final notifier = ref.read(libraryProvider.notifier);
    final raw = _searchQuery.isEmpty
        ? libState.tracks
        : notifier.searchTracksSync(_searchQuery);
    final tracks = _sortTracks(raw);

    if (libState.isEmpty && !libState.isScanning) {
      return _buildEmptyState(
        icon: Icons.library_music_rounded,
        message: AppLocalizations.of(context).emptyLibrary,
        subMessage: AppLocalizations.of(context).emptyLibraryRescan,
      );
    }
    if (tracks.isEmpty) {
      return _buildEmptyState(
        icon: Icons.search_off_rounded,
        message: AppLocalizations.of(context).noResults,
        subMessage: '${AppLocalizations.of(context).noMusic} « $_searchQuery »',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceSm,
      ),
      itemCount: tracks.length,
      itemBuilder: (_, i) => _LibraryTrackTile(
        track: tracks[i],
        onTap: () => _play(tracks[i], tracks),
        onFavTap: () async {
          await PlayHistoryService().toggleFavorite(tracks[i].id);
          setState(() {});
        },
        onMenuTap: () => _showTrackMenu(tracks[i], tracks),
        isFav: PlayHistoryService().isFavorite(tracks[i].id),
      ),
    );
  }

  Widget _buildGenreTab(
    LibraryState libState,
    LibraryCategorizedData categorized,
  ) {
    final genres = categorized.allGenres;

    if (genres.isEmpty) {
      return _buildEmptyState(
        icon: Icons.category_rounded,
        message: AppLocalizations.of(context).noGenresFound,
        subMessage: AppLocalizations.of(context).noGenresDesc,
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: MudooTheme.spaceSm,
        mainAxisSpacing: MudooTheme.spaceSm,
        childAspectRatio: 1.5,
      ),
      itemCount: genres.length,
      itemBuilder: (_, i) {
        final genre = genres[i];
        final count = (categorized.byGenre[genre] ?? []).length;
        final colors = [
          [MudooTheme.accent, MudooTheme.secondaryAccent],
          [MudooTheme.secondaryAccent, MudooTheme.tertiaryAccent],
          [MudooTheme.tertiaryAccent, MudooTheme.accent],
          [MudooTheme.error, MudooTheme.accent],
        ];
        final colorPair = colors[i % colors.length];
        final tileColor = colorPair[0];
        return GestureDetector(
          onTap: () => HapticService().tap(),
          child: Container(
            decoration: BoxDecoration(
              color: context.adaptiveSurface,
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              border: Border.all(color: context.adaptiveOutline),
            ),
            padding: const EdgeInsets.all(MudooTheme.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: tileColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      genre.isNotEmpty ? genre[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  genre,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.adaptiveText,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '$count morceau${count != 1 ? 'x' : ''}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.adaptiveMutedText,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildArtistsTab(
    LibraryState libState,
    LibraryCategorizedData categorized,
  ) {
    final byArtist = categorized.byArtist;
    final artists = categorized.allArtists;

    if (artists.isEmpty) {
      return _buildEmptyState(
        icon: Icons.person_rounded,
        message: AppLocalizations.of(context).noArtistsFound,
        subMessage: AppLocalizations.of(context).noArtistsDesc,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      itemCount: artists.length,
      itemBuilder: (_, i) {
        final artist = artists[i];
        final tracks = byArtist[artist]!;
        return Container(
          margin: const EdgeInsets.only(bottom: MudooTheme.spaceSm),
          decoration: BoxDecoration(
            color: context.adaptiveSurface,
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            border: Border.all(color: context.adaptiveOutline),
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: MudooTheme.accent,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    _initials(artist),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              title: Text(
                artist,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: context.adaptiveText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                '${tracks.length} morceau${tracks.length != 1 ? 'x' : ''}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.adaptiveMutedText,
                ),
              ),
              trailing: const Icon(
                Icons.play_arrow_rounded,
                color: MudooTheme.accent,
              ),
              onTap: () {
                HapticService().tap();
                if (tracks.isNotEmpty) _play(tracks.first, tracks);
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildAlbumsTab(
    LibraryState libState,
    LibraryCategorizedData categorized,
  ) {
    final byAlbum = categorized.byAlbum;
    final albums = categorized.allAlbums;

    if (albums.isEmpty) {
      return _buildEmptyState(
        icon: Icons.album_rounded,
        message: AppLocalizations.of(context).noAlbumsFound,
        subMessage: AppLocalizations.of(context).noAlbumsDesc,
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: MudooTheme.spaceSm,
        mainAxisSpacing: MudooTheme.spaceSm,
        childAspectRatio: 0.85,
      ),
      itemCount: albums.length,
      itemBuilder: (_, i) {
        final album = albums[i];
        final tracks = byAlbum[album]!;
        return GestureDetector(
          onTap: () {
            HapticService().tap();
            if (tracks.isNotEmpty) _play(tracks.first, tracks);
          },
          child: Container(
            decoration: BoxDecoration(
              color: context.adaptiveSurface,
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              border: Border.all(color: context.adaptiveOutline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 120,
                  decoration: const BoxDecoration(
                    color: MudooTheme.accent,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(MudooTheme.radiusMd),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      _initials(album),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 34,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(MudooTheme.spaceSm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        album,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: context.adaptiveText,
                              fontWeight: FontWeight.w600,
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tracks.first.artist,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: context.adaptiveMutedText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${tracks.length} titre${tracks.length != 1 ? 's' : ''}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: MudooTheme.accent,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── HELPERS ───────────────────────────────────────────────

  /// Initiales (max 2 lettres) pour les tuiles artiste/album,
  /// comme dans la référence Mudoo-Web.
  static String _initials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) {
      return words[0].substring(0, words[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  Color _getLanguageColor(String language) {
    final Map<String, Color> languageColors = {
      'Créole haïtien': Colors.red,
      'Créole antillais': Colors.orange,
      'Français': Colors.blue,
      'Anglais': Colors.purple,
      'Espagnol': Colors.green,
      'Portugais': Colors.teal,
      'Portugais/Brésilien': Colors.teal,
      'Allemand': Colors.yellow,
      'Italien': Colors.pink,
      'Russe': Colors.indigo,
      'Arabe': Colors.brown,
      'Chinois': Colors.red,
      'Japonais': Colors.deepPurple,
      'Coréen': Colors.lightBlue,
      'Langues africaines': Colors.green,
      'Anglais/Jamaïcain': Colors.yellow,
    };
    return languageColors[language] ?? MudooTheme.accent;
  }

  Color _getStyleColor(String style) {
    final Map<String, Color> styleColors = {
      'Compas/Kadans': Colors.red,
      'Zouk/Romantique': Colors.pink,
      'Musique racine/Vodou': Colors.brown,
      'Rap/Hip-Hop': Colors.purple,
      'R&B/Soul': Colors.blue,
      'Reggae': Colors.green,
      'Dancehall': Colors.yellow,
      'Latino/Salsa': Colors.orange,
      'Reggaeton/Latino': Colors.deepOrange,
      'Afrobeat/Afro-pop': Colors.teal,
      'Highlife': Colors.lightGreen,
      'Électronique/EDM': Colors.cyan,
      'Jazz/Blues': Colors.indigo,
      'Classique': Colors.amber,
      'Acoustique/Folk': Colors.lime,
      'Instrumental': Colors.grey,
      'Gospel/Spirituel': Colors.deepPurple,
    };
    return styleColors[style] ?? MudooTheme.accent;
  }

  void _showLanguageTracks(String language, List<AudioTrack> tracks) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: context.adaptiveBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.adaptiveOutline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(MudooTheme.spaceMd),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _getLanguageColor(language),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          _initials(language),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            language,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: context.adaptiveText,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          Text(
                            '${tracks.length} morceaux',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: context.adaptiveMutedText),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.play_circle_fill_rounded),
                      color: MudooTheme.accent,
                      iconSize: 48,
                      onPressed: () {
                        if (tracks.isNotEmpty) {
                          _play(tracks.first, tracks);
                          Navigator.pop(context);
                        }
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  padding: const EdgeInsets.symmetric(
                    horizontal: MudooTheme.spaceMd,
                  ),
                  itemCount: tracks.length,
                  itemBuilder: (_, i) => _LibraryTrackTile(
                    track: tracks[i],
                    onTap: () {
                      _play(tracks[i], tracks);
                      Navigator.pop(context);
                    },
                    onFavTap: () async {
                      await PlayHistoryService().toggleFavorite(tracks[i].id);
                    },
                    onMenuTap: () => _showTrackMenu(tracks[i], tracks),
                    isFav: PlayHistoryService().isFavorite(tracks[i].id),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStyleTracks(String style, List<AudioTrack> tracks) {
    _showLanguageTracks(style, tracks);
  }

  void _showSortMenu() {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: context.adaptiveBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.adaptiveOutline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Trier par',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: context.adaptiveText,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _sortOption(l10n.sortByTitle, 'title', Icons.sort_by_alpha_rounded),
            _sortOption(l10n.sortByArtist, 'artist', Icons.person_rounded),
            _sortOption(l10n.sortByAlbum, 'album', Icons.album_rounded),
            _sortOption(l10n.sortByDuration, 'duration', Icons.timer_rounded),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _sortOption(String label, String value, IconData icon) {
    final isSelected = _sortBy == value;
    return ListTile(
      leading: Icon(
        icon,
        color: isSelected ? MudooTheme.accent : context.adaptiveMutedText,
      ),
      title: Text(
        label,
        style: TextStyle(
          color: isSelected ? MudooTheme.accent : context.adaptiveText,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_rounded, color: MudooTheme.accent)
          : null,
      onTap: () {
        HapticService().tap();
        setState(() => _sortBy = value);
        Navigator.pop(context);
      },
    );
  }

  List<AudioTrack> _sortTracks(List<AudioTrack> tracks) {
    final list = List<AudioTrack>.from(tracks);
    switch (_sortBy) {
      case 'artist':
        list.sort((a, b) => a.artist.compareTo(b.artist));
      case 'album':
        list.sort((a, b) => a.album.compareTo(b.album));
      case 'duration':
        list.sort((a, b) => b.durationMs.compareTo(a.durationMs));
      default:
        list.sort((a, b) => a.displayTitle.compareTo(b.displayTitle));
    }
    return list;
  }

  void _play(AudioTrack track, List<AudioTrack> queue) {
    HapticService().action();
    AudioLibraryManager().playTrack(track, queue: queue);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NowPlayingScreen(
          song: {'title': track.displayTitle, 'artist': track.artist},
        ),
      ),
    );
  }

  void _showTrackMenu(AudioTrack track, List<AudioTrack> queue) {
    HapticService().tap();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: BoxDecoration(
          color: context.adaptiveBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.adaptiveOutline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  track.displayTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.adaptiveText,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 12),
              _trackMenuItem(
                icon: Icons.play_arrow_rounded,
                label: 'Lire',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _play(track, queue);
                },
              ),
              _trackMenuItem(
                icon: Icons.queue_music_rounded,
                label: 'Ajouter à la file',
                onTap: () {
                  Navigator.pop(sheetContext);
                  UnifiedAudioService.instance.addToQueue(
                    TrackEntity.fromAudioTrack(track),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ajouté à la file d\'attente'),
                      behavior: SnackBarBehavior.floating,
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
              _trackMenuItem(
                icon: Icons.playlist_add_rounded,
                label: 'Ajouter à une playlist',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showTrackPlaylistPicker(track);
                },
              ),
              _trackMenuItem(
                icon: Icons.edit_rounded,
                label: 'Modifier les infos',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditTrackScreen(
                        track: Song(
                          id: track.id,
                          title: track.displayTitle,
                          artist: track.artist,
                          album: track.album,
                          albumArt: track.albumArtPath ?? '',
                          duration: track.durationMs,
                          filePath: track.path,
                          genre: track.genre ?? 'Unknown',
                          year: track.year ?? 0,
                          trackNumber: track.trackNumber ?? 0,
                          addedDate: track.lastModified ?? DateTime.now(),
                          lastPlayed: DateTime.now(),
                        ),
                        onSave: (_) {},
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _trackMenuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: context.adaptiveText, size: 22),
      title: Text(label, style: TextStyle(color: context.adaptiveText)),
      onTap: onTap,
    );
  }

  void _showTrackPlaylistPicker(AudioTrack track) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => Container(
        decoration: BoxDecoration(
          color: context.adaptiveBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.adaptiveOutline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Ajouter à une playlist',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: context.adaptiveText,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Consumer(
                builder: (consumerContext, consumerRef, _) {
                  final playlists = consumerRef.watch(playlistProvider);
                  if (playlists.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'Aucune playlist pour le moment',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: context.adaptiveMutedText,
                        ),
                      ),
                    );
                  }
                  return ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: playlists.length,
                      itemBuilder: (itemContext, index) {
                        final playlist = playlists[index];
                        return ListTile(
                          leading: Icon(
                            Icons.queue_music_rounded,
                            color: context.adaptiveMutedText,
                          ),
                          title: Text(
                            playlist.name,
                            style: TextStyle(color: context.adaptiveText),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${playlist.trackCount} titres',
                            style: TextStyle(color: context.adaptiveMutedText),
                          ),
                          onTap: () async {
                            Navigator.pop(sheetContext);
                            await consumerRef
                                .read(playlistProvider.notifier)
                                .addTrack(playlist.id, track);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Ajouté à « ${playlist.name} »'),
                                behavior: SnackBarBehavior.floating,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  );
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.playlist_add_rounded,
                  color: context.adaptiveText,
                ),
                title: Text(
                  'Nouvelle playlist',
                  style: TextStyle(color: context.adaptiveText),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showCreatePlaylistDialog(track);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  void _showCreatePlaylistDialog(AudioTrack track) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.adaptiveSurface,
        title: Text(
          'Nouvelle playlist',
          style: TextStyle(color: context.adaptiveText),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: context.adaptiveText),
          decoration: InputDecoration(
            hintText: 'Nom de la playlist',
            hintStyle: TextStyle(color: context.adaptiveMutedText),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(dialogContext);
              final playlist = await PlaylistService().create(name: name);
              await ref
                  .read(playlistProvider.notifier)
                  .addTrack(playlist.id, track);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Ajouté à « $name »'),
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            child: const Text('Créer'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String message,
    required String subMessage,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MudooTheme.spaceLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(MudooTheme.spaceLg),
              decoration: BoxDecoration(
                color: MudooTheme.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(icon, size: 48, color: context.adaptiveMutedText),
            ),
            const SizedBox(height: MudooTheme.spaceMd),
            Text(
              message,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: context.adaptiveTextOnSurface,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: MudooTheme.spaceSm),
            Text(
              subMessage,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.adaptiveMutedText),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// WIDGETS RÉUTILISABLES
// ═══════════════════════════════════════════════════════════════

// ============================================================
// TRACK TILE WIDGET
// ============================================================

class _LibraryTrackTile extends StatelessWidget {
  final AudioTrack track;
  final VoidCallback onTap;
  final VoidCallback onFavTap;
  final VoidCallback onMenuTap;
  final bool isFav;

  const _LibraryTrackTile({
    required this.track,
    required this.onTap,
    required this.onFavTap,
    required this.onMenuTap,
    required this.isFav,
  });

  String get _subtitle {
    final artist = track.artist.trim();
    final album = track.album.trim();
    final showAlbum =
        album.isNotEmpty &&
        album.toLowerCase() != 'unknown album' &&
        album != artist;
    if (showAlbum) return '$artist · $album';
    return artist;
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 4,
          vertical: MudooTheme.spaceSm,
        ),
        child: Row(
          children: [
            // Cover — flat surface; animated bars when this track is playing
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: context.adaptiveSurface,
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
              child: ValueListenableBuilder<TrackEntity?>(
                valueListenable: UnifiedAudioService.instance.currentTrack,
                builder: (context, current, _) {
                  final isCurrent = current?.id == track.id;
                  if (!isCurrent) {
                    return Icon(
                      Icons.music_note_rounded,
                      color: context.adaptiveMutedText,
                      size: 22,
                    );
                  }
                  return ValueListenableBuilder<bool>(
                    valueListenable: UnifiedAudioService.instance.isPlaying,
                    builder: (context, playing, _) => Center(
                      child: PlayingBarsIndicator(
                        color: MudooTheme.accent,
                        height: 16,
                        barWidth: 3,
                        gap: 3,
                        animate: playing,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            // Info — title turns accent on the currently playing track
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ValueListenableBuilder<TrackEntity?>(
                    valueListenable: UnifiedAudioService.instance.currentTrack,
                    builder: (context, current, _) => Text(
                      track.displayTitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: current?.id == track.id
                            ? MudooTheme.accent
                            : context.adaptiveText,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _subtitle,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: context.adaptiveMutedText,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            // Duration
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                track.formattedDuration,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.adaptiveMutedText,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            // Fav button
            GestureDetector(
              onTap: onFavTap,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  isFav
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isFav ? MudooTheme.error : context.adaptiveMutedText,
                  size: 18,
                ),
              ),
            ),
            // Overflow menu
            GestureDetector(
              onTap: onMenuTap,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  Icons.more_vert_rounded,
                  color: context.adaptiveMutedText,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

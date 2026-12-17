// cspell:disable
import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/play_history_service.dart';
import '../../localization/app_localizations.dart';
import '../../models/audio_track.dart';
import '../../providers/library_provider.dart';
import '../../services/audio_library_manager.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';
import 'futurist_now_playing_screen.dart';
import '../widgets/common/track_artwork_widget.dart';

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
  Timer? _searchDebounce;
  String _searchQuery = '';
  String _sortBy = 'title';
  int _selectedFilterIndex = 0;

  // Catégories de filtres horizontaux
  final List<Map<String, dynamic>> _filterCategories = [
    {
      'name': 'Tout',
      'icon': Icons.library_music_rounded,
      'color': Colors.purple,
    },
    {'name': 'Langue', 'icon': Icons.language_rounded, 'color': Colors.blue},
    {'name': 'Style', 'icon': Icons.style_rounded, 'color': Colors.orange},
    {'name': 'Genre', 'icon': Icons.category_rounded, 'color': Colors.green},
    {'name': 'Artiste', 'icon': Icons.person_rounded, 'color': Colors.red},
    {'name': 'Album', 'icon': Icons.album_rounded, 'color': Colors.teal},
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
    if (_selectedFilterIndex != _tabController.index && mounted) {
      setState(() => _selectedFilterIndex = _tabController.index);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _searchDebounce?.cancel();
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
            if (libState.error != null)
              SliverToBoxAdapter(
                child: _buildLibraryErrorBanner(notifier),
              ),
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
    return Container(
      margin: const EdgeInsets.all(MudooTheme.spaceMd),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
          child: Container(
            padding: const EdgeInsets.all(MudooTheme.spaceMd),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  context.adaptiveSurface.withValues(alpha: 0.8),
                  context.adaptiveSurface.withValues(alpha: 0.4),
                ],
              ),
              borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
              border: Border.all(
                color: MudooTheme.accent.withValues(alpha: 0.3),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: MudooTheme.accent.withValues(alpha: 0.1),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: const SweepGradient(
                      colors: [
                        MudooTheme.accent,
                        MudooTheme.secondaryAccent,
                        MudooTheme.accent,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                    boxShadow: [
                      BoxShadow(
                        color: MudooTheme.accent.withValues(alpha: 0.4),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.library_music_rounded,
                    color: context.adaptiveText,
                    size: 24,
                  ),
                ),
                const SizedBox(width: MudooTheme.spaceSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.library,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: context.adaptiveText,
                              letterSpacing: 0.2,
                            ),
                      ),
                      if (libState.trackCount > 0)
                        Text(
                          '${libState.trackCount} morceaux • ${categorized.allLanguages.length} ${categorized.allLanguages.length == 1 ? 'langue' : 'langues'}',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: context.adaptiveMutedText),
                        ),
                    ],
                  ),
                ),
                _FuturisticIconBtn(
                  icon: Icons.sort_rounded,
                  onTap: _showSortMenu,
                  tooltip: 'Trier',
                ),
                const SizedBox(width: 8),
                _FuturisticIconBtn(
                  icon: Icons.refresh_rounded,
                  onTap: () {
                    HapticService().action();
                    ref.read(libraryProvider.notifier).scanMusic();
                  },
                  tooltip: l10n.rescan,
                ),
              ],
            ),
          ),
        ),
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: context.adaptiveSurface.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
              border: Border.all(
                color: context.adaptiveOutline.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.search_rounded,
                  color: context.adaptiveMutedText,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (value) {
                      _searchDebounce?.cancel();
                      _searchDebounce = Timer(
                        const Duration(milliseconds: 180),
                        () {
                          if (!mounted) return;
                          final query = value.trim();
                          if (query != _searchQuery) {
                            setState(() => _searchQuery = query);
                          }
                        },
                      );
                    },
                    style: TextStyle(color: context.adaptiveText, fontSize: 15),
                    decoration: InputDecoration(
                      hintText: l10n.searchHint,
                      hintStyle: TextStyle(
                        color: context.adaptiveMutedText,
                        fontSize: 15,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (_searchQuery.isNotEmpty)
                  IconButton(
                    tooltip: 'Effacer la recherche',
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 36,
                    ),
                    onPressed: () {
                      HapticService().tap();
                      _searchDebounce?.cancel();
                      _searchCtrl.clear();
                      setState(() => _searchQuery = '');
                    },
                    icon: Icon(
                      Icons.close_rounded,
                      color: context.adaptiveMutedText,
                      size: 18,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // CATÉGORIES HORIZONTALES (DÉFILEMENT DROITE → GAUCHE)
  // ═══════════════════════════════════════════════════════════

  Widget _buildHorizontalCategories(LibraryState libState) {
    final categorized = ref.watch(libraryCategorizedProvider);
    final counts = <int>[
      libState.trackCount,
      categorized.allLanguages.length,
      categorized.allStyles.length,
      categorized.allGenres.length,
      categorized.allArtists.length,
      categorized.allAlbums.length,
    ];

    return SizedBox(
      height: 58,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: MudooTheme.spaceMd,
          vertical: 4,
        ),
        itemCount: _filterCategories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = _filterCategories[index];
          final isSelected = _selectedFilterIndex == index;
          final color = category['color'] as Color;
          return Semantics(
            button: true,
            selected: isSelected,
            label: '${category['name']}, ${counts[index]} éléments',
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                onTap: () {
                  HapticService().tap();
                  setState(() => _selectedFilterIndex = index);
                  _tabController.animateTo(index);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: isSelected ? MudooTheme.accentGradient : null,
                    color: isSelected ? null : context.adaptiveSurface,
                    borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                    border: Border.all(
                      color: isSelected
                          ? MudooTheme.accent.withValues(alpha: 0.65)
                          : context.adaptiveOutline.withValues(alpha: 0.7),
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: MudooTheme.accent.withValues(alpha: 0.22),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        category['icon'] as IconData,
                        size: 17,
                        color: isSelected ? Colors.white : color,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        category['name'] as String,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: isSelected ? Colors.white : context.adaptiveText,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        counts[index].toString(),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.82)
                              : context.adaptiveMutedText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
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
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            MudooTheme.accent.withValues(alpha: 0.15),
            MudooTheme.secondaryAccent.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        border: Border.all(
          color: MudooTheme.accent.withValues(alpha: 0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: MudooTheme.accent.withValues(alpha: 0.1),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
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
                  gradient: MudooTheme.accentGradient,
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
                    gradient: MudooTheme.accentGradient,
                    borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                  ),
                  child: Text(
                    '${(pct * 100).toInt()}%',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: context.adaptiveText,
                      fontWeight: FontWeight.bold,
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

  Widget _buildLibraryErrorBanner(LibraryNotifier notifier) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceSm,
      ),
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer.withValues(
          alpha: 0.55,
        ),
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(
          color: Theme.of(context).colorScheme.error.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(width: MudooTheme.spaceSm),
          const Expanded(
            child: Text(
              'La bibliothèque n’a pas pu être actualisée. Tes morceaux existants sont conservés.',
            ),
          ),
          TextButton(
            onPressed: notifier.scanMusic,
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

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
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withValues(alpha: 0.15),
                color.withValues(alpha: 0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: ListTile(
            leading: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, color.withValues(alpha: 0.7)],
                ),
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
              child: const Icon(
                Icons.language_rounded,
                color: Colors.white,
                size: 24,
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
            trailing: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.play_arrow_rounded, color: color, size: 20),
            ),
            onTap: () {
              HapticService().tap();
              _showLanguageTracks(language, tracks);
            },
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
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  color.withValues(alpha: 0.2),
                  color.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            padding: const EdgeInsets.all(MudooTheme.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.music_note_rounded, color: color, size: 28),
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
      padding: EdgeInsets.fromLTRB(
        MudooTheme.spaceMd,
        MudooTheme.spaceSm,
        MudooTheme.spaceMd,
        MediaQuery.paddingOf(context).bottom + 116,
      ),
      itemCount: tracks.length,
      itemBuilder: (_, i) => _LibraryTrackTile(
        track: tracks[i],
        onTap: () => _play(tracks[i], tracks),
        onFavTap: () async {
          await PlayHistoryService().toggleFavorite(tracks[i].id);
          setState(() {});
        },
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
        return GestureDetector(
          onTap: () => HapticService().tap(),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colorPair[0].withValues(alpha: 0.2),
                  colorPair[1].withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              border: Border.all(color: colorPair[0].withValues(alpha: 0.3)),
            ),
            padding: const EdgeInsets.all(MudooTheme.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.queue_music_rounded, color: colorPair[0], size: 28),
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
          child: ListTile(
            leading: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                gradient: MudooTheme.accentGradient,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  artist.isNotEmpty ? artist[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: context.adaptiveText,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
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
                    gradient: MudooTheme.accentGradient,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(MudooTheme.radiusMd),
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.album_rounded,
                      color: context.adaptiveText,
                      size: 48,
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
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _getLanguageColor(language),
                            _getLanguageColor(language).withValues(alpha: 0.7),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.language_rounded,
                        color: Colors.white,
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

class _FuturisticIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  const _FuturisticIconBtn({
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: context.adaptiveSurfaceVariant.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            border: Border.all(
              color: context.adaptiveOutline.withValues(alpha: 0.5),
            ),
          ),
          child: Icon(icon, color: context.adaptiveTextOnSurface, size: 20),
        ),
      ),
    );
  }
}

// ============================================================
// TRACK TILE WIDGET
// ============================================================

class _LibraryTrackTile extends StatelessWidget {
  final AudioTrack track;
  final VoidCallback onTap;
  final VoidCallback onFavTap;
  final bool isFav;

  const _LibraryTrackTile({
    required this.track,
    required this.onTap,
    required this.onFavTap,
    required this.isFav,
  });

  @override
  Widget build(BuildContext context) {
    final hasDuration = track.durationMs > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.adaptiveOutline.withValues(alpha: 0.55),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                TrackArtwork(
                  trackId: track.id,
                  albumArtPath: track.albumArtPath,
                  size: 54,
                  borderRadius: BorderRadius.circular(13),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        track.displayTitle,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: context.adaptiveText,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.05,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              track.artist,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: context.adaptiveMutedText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (track.language != null && track.language!.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: MudooTheme.accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  track.language!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: MudooTheme.accent,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(width: 8),
                          Text(
                            hasDuration ? track.formattedDuration : '—',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: context.adaptiveMutedText,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: isFav ? 'Retirer des favoris' : 'Ajouter aux favoris',
                  visualDensity: VisualDensity.compact,
                  onPressed: onFavTap,
                  icon: Icon(
                    isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: isFav ? MudooTheme.error : context.adaptiveMutedText,
                    size: 21,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

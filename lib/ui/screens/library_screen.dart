// cspell:disable
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/play_history_service.dart';
import '../../localization/app_localizations.dart';
import '../../models/audio_track.dart';
import '../../models/playlist_model.dart';
import '../../providers/library_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../services/audio_library_manager.dart';
import '../../services/unified_audio_service.dart';
import '../../ui/navigation/playback_navigation.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';
import '../../ui/screens/edit_track_screen.dart';
import '../../ui/screens/library/duplicate_review_screen.dart';
import '../../ui/widgets/common/track_overflow_menu.dart';
import '../../widgets/multi_select_toolbar.dart';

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
  late PageController _chipPageController;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _sortBy = 'title';
  bool _sortAscending = true;
  int _selectedFilterIndex = 0;
  // Guard: index being synced from tab→chip (-1 = none in progress)
  int _syncTargetRealIndex = -1;

  // Multi-select state
  bool _isSelectionMode = false;
  final Set<String> _selectedTrackIds = {};
  DateTime? _lastHandledScanReportAt;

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
    {
      'name': 'Playlists',
      'icon': Icons.playlist_play_rounded,
      'color': Colors.deepPurple,
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
    _tabController.animation!.addListener(_onTabAnimationTick);
    _tabController.addListener(_onTabHaptic);
    // PageController: infinite carousel (length * 1000), start in middle
    _chipPageController = PageController(
      initialPage: _filterCategories.length * 500,
      viewportFraction: 0.30,
    );
    _chipPageController.addListener(_onChipPageChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(libraryProvider.notifier).loadLibrary();
    });
  }

  Widget _buildLastScanReportCard(LibraryState state) {
    final report = state.lastScanReport;
    if (report == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(
        MudooTheme.spaceMd,
        0,
        MudooTheme.spaceMd,
        MudooTheme.spaceSm,
      ),
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        border: Border.all(
          color: context.adaptiveOutline.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${l10n.scanCompleted} • ${report.uniqueTracks}/${report.totalTracksFound} • ${l10n.duplicatesFound(report.duplicateTracks)}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: context.adaptiveText),
            ),
          ),
          if (report.duplicateTracks > 0)
            TextButton(
              onPressed: () => _openDuplicateReview(state),
              child: Text(l10n.duplicatesDetected),
            ),
        ],
      ),
    );
  }

  void _handleScanReport(LibraryState state) {
    final report = state.lastScanReport;
    if (report == null || state.isScanning) return;
    if (_lastHandledScanReportAt == report.generatedAt) return;

    _lastHandledScanReportAt = report.generatedAt;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      final hasDuplicates = report.duplicateTracks > 0;
      if (hasDuplicates) {
        NotificationService().showDuplicatesDetected(report.duplicateTracks);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasDuplicates
                ? l10n.duplicatesFound(report.duplicateTracks)
                : l10n.scanCompleted,
          ),
          backgroundColor: hasDuplicates
              ? MudooTheme.surfaceVariant
              : MudooTheme.accent,
          action: hasDuplicates
              ? SnackBarAction(
                  label: l10n.duplicatesDetected,
                  onPressed: () => _openDuplicateReview(state),
                )
              : null,
        ),
      );
    });
  }

  void _openDuplicateReview(LibraryState state) {
    final report = state.lastScanReport;
    if (report == null || report.duplicateGroups.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DuplicateReviewScreen(groups: report.duplicateGroups),
      ),
    );
  }

  /// Tab animation → real-time chip carousel sync (fires every frame at 60fps).
  /// Guard ensures setState fires at most once per swipe (at 0.5 midpoint).
  void _onTabAnimationTick() {
    if (!mounted) return;
    final int newIndex = _tabController.animation!.value.round().clamp(
      0,
      _filterCategories.length - 1,
    );
    if (_selectedFilterIndex != newIndex) {
      setState(() => _selectedFilterIndex = newIndex);
      _syncChipToTab(newIndex);
    }
  }

  /// Only used for haptic feedback on programmatic tab changes.
  void _onTabHaptic() {
    if (_tabController.indexIsChanging) HapticService().light();
  }

  /// Chip PageView scroll → tab content sync.
  /// Skipped when chip is being driven by a tab change (_syncTargetRealIndex set).
  void _onChipPageChanged() {
    if (!mounted || _syncTargetRealIndex != -1) return;
    final double page = _chipPageController.page ?? 0.0;
    final int newIndex = page.round() % _filterCategories.length;
    if (_selectedFilterIndex != newIndex) {
      setState(() => _selectedFilterIndex = newIndex);
      if (_tabController.index != newIndex) {
        _tabController.animateTo(newIndex, duration: Duration.zero);
      }
    }
  }

  /// Tab → chip carousel sync (shortest wrap-around path).
  /// Sets _syncTargetRealIndex to block circular updates in _onChipPageChanged.
  void _syncChipToTab(int index) {
    if (!_chipPageController.hasClients) return;
    final int currentPage = _chipPageController.page!.round();
    final int currentReal = currentPage % _filterCategories.length;
    if (currentReal == index) return;

    final int len = _filterCategories.length;
    int diff = index - currentReal;
    // Take shortest path (wrap-around)
    if (diff > len ~/ 2) diff -= len;
    if (diff < -(len ~/ 2)) diff += len;
    final int target = currentPage + diff;

    _syncTargetRealIndex = index;
    if (!_tabController.indexIsChanging) {
      // User swiping content → jump chip instantly (no conflicting animation)
      _chipPageController.jumpToPage(target);
      _syncTargetRealIndex = -1;
    } else {
      // Programmatic tab change → smooth chip carousel animation
      _chipPageController
          .animateToPage(
            target,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
          )
          .then((_) => _syncTargetRealIndex = -1);
    }
  }

  @override
  void dispose() {
    _tabController.animation?.removeListener(_onTabAnimationTick);
    _tabController.removeListener(_onTabHaptic);
    _tabController.dispose();
    _chipPageController.removeListener(_onChipPageChanged);
    _chipPageController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final libState = ref.watch(libraryProvider);
    final notifier = ref.read(libraryProvider.notifier);

    _handleScanReport(libState);

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          SafeArea(
            bottom: !_isSelectionMode,
            child: NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                SliverToBoxAdapter(
                  child: _buildFuturisticHeader(l10n, libState, notifier),
                ),
                SliverToBoxAdapter(child: _buildSearchBar(l10n)),
                SliverToBoxAdapter(child: _buildHorizontalCategories(libState)),
                if (libState.isScanning)
                  SliverToBoxAdapter(child: _buildScanBanner(libState)),
                if (!libState.isScanning && libState.lastScanReport != null)
                  SliverToBoxAdapter(child: _buildLastScanReportCard(libState)),
              ],
              body: _buildContent(libState, notifier),
            ),
          ),
          if (_isSelectionMode)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: MultiSelectToolbar(
                selectedCount: _selectedTrackIds.length,
                totalCount: libState.trackCount,
                onCancel: _exitSelectionMode,
                onSelectAll: _toggleSelectAll,
                onDeleteSelected: _deleteSelectedPermanently,
              ),
            ),
        ],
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
    return Container(
      margin: const EdgeInsets.all(MudooTheme.spaceMd),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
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
                              letterSpacing: 1.2,
                            ),
                      ),
                      if (libState.trackCount > 0)
                        Text(
                          '${libState.trackCount} morceaux • ${notifier.allLanguages.length} langues',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: context.adaptiveMutedText),
                        ),
                    ],
                  ),
                ),
                if ((libState.lastScanReport?.duplicateTracks ?? 0) > 0) ...[
                  _FuturisticIconBtn(
                    icon: Icons.content_copy_rounded,
                    onTap: () => _openDuplicateReview(libState),
                    tooltip: l10n.duplicatesDetected,
                    iconColor: Colors.orangeAccent,
                  ),
                  const SizedBox(width: 8),
                ],
                _FuturisticIconBtn(
                  icon: Icons.sort_rounded,
                  onTap: _showSortMenu,
                  tooltip: AppLocalizations.of(context).sortBy,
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
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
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
                    onChanged: (v) {
                      setState(() => _searchQuery = v);
                      // Switch instantly to "Tout" tab (index 0) on any search input
                      if (v.isNotEmpty && _tabController.index != 0) {
                        _tabController.animateTo(
                          0,
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                        );
                      }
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
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // CATÉGORIES — CAROUSEL INFINI (PageView + AnimatedBuilder)
  // ═══════════════════════════════════════════════════════════

  Widget _buildHorizontalCategories(LibraryState libState) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: MudooTheme.spaceMd),
      height: 90,
      child: PageView.builder(
        controller: _chipPageController,
        // Infinite items: wrap-around carousel feel
        itemCount: _filterCategories.length * 1000,
        itemBuilder: (context, index) {
          final int realIndex = index % _filterCategories.length;
          final category = _filterCategories[realIndex];
          final bool isSelected = _selectedFilterIndex == realIndex;

          // Per-frame scale + opacity interpolation via AnimatedBuilder
          return AnimatedBuilder(
            animation: _chipPageController,
            builder: (context, child) {
              double scale = 0.82;
              double opacity = 0.50;
              if (_chipPageController.hasClients &&
                  _chipPageController.page != null) {
                final double dist = (_chipPageController.page! - index)
                    .abs()
                    .clamp(0.0, 1.0);
                scale = 1.0 - dist * 0.18; // 0.82 → 1.0
                opacity = 1.0 - dist * 0.50; // 0.50 → 1.0
              }
              return Transform.scale(
                scale: scale,
                child: Opacity(
                  opacity: opacity,
                  child: GestureDetector(
                    onTap: () {
                      HapticService().tap();
                      // 1. Immediately apply intent (tab + index)
                      _syncTargetRealIndex = realIndex;
                      setState(() => _selectedFilterIndex = realIndex);
                      if (_tabController.index != realIndex) {
                        _tabController.animateTo(
                          realIndex,
                          duration: Duration.zero,
                        );
                      }
                      // 2. Animate chip to center
                      _chipPageController
                          .animateToPage(
                            index,
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOutCubic,
                          )
                          .then((_) => _syncTargetRealIndex = -1);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  (category['color'] as Color).withValues(
                                    alpha: 0.8,
                                  ),
                                  category['color'] as Color,
                                ],
                              )
                            : null,
                        color: isSelected ? null : context.adaptiveSurface,
                        borderRadius: BorderRadius.circular(
                          MudooTheme.radiusLg,
                        ),
                        border: Border.all(
                          color: isSelected
                              ? (category['color'] as Color).withValues(
                                  alpha: 0.5,
                                )
                              : context.adaptiveOutline,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: (category['color'] as Color)
                                      .withValues(alpha: 0.35),
                                  blurRadius: 14,
                                  spreadRadius: 2,
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            category['icon'] as IconData,
                            color: isSelected
                                ? Colors.white
                                : category['color'] as Color,
                            size: 26,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            category['name'] as String,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: isSelected
                                      ? Colors.white
                                      : context.adaptiveMutedText,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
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

  Widget _buildContent(LibraryState libState, LibraryNotifier notifier) {
    final playlists = ref.watch(playlistProvider);
    return TabBarView(
      controller: _tabController,
      children: [
        _buildAllTab(libState),
        _buildLanguageTab(libState, notifier),
        _buildStyleTab(libState, notifier),
        _buildGenreTab(libState, notifier),
        _buildArtistsTab(libState, notifier),
        _buildAlbumsTab(libState, notifier),
        _buildPlaylistsTab(libState, playlists),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ONGLET: LANGUE (NOUVEAUTÉ PRINCIPALE)
  // ═══════════════════════════════════════════════════════════

  Widget _buildLanguageTab(LibraryState libState, LibraryNotifier notifier) {
    final languages = notifier.allLanguages;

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
        final tracks = notifier.getByLanguage(language);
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

  Widget _buildStyleTab(LibraryState libState, LibraryNotifier notifier) {
    final styles = notifier.allStyles;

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
        final tracks = notifier.byStyle[style] ?? [];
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
        : notifier.searchTracks(_searchQuery);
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
        isSelected: _selectedTrackIds.contains(tracks[i].id),
        onTap: () {
          if (_isSelectionMode) {
            _toggleTrackSelection(tracks[i].id);
          } else {
            _play(tracks[i], tracks);
          }
        },
        onLongPress: () => _isSelectionMode
            ? _toggleTrackSelection(tracks[i].id)
            : _enterSelectionMode(tracks[i].id),
        onFavTap: () async {
          await PlayHistoryService().toggleFavorite(tracks[i].id);
          setState(() {});
        },
        onOverflowTap: _isSelectionMode
            ? null
            : () => _showTrackOverflowMenu(tracks[i], tracks),
        isFav: PlayHistoryService().isFavorite(tracks[i].id),
      ),
    );
  }

  Widget _buildGenreTab(LibraryState libState, LibraryNotifier notifier) {
    // O(1) lookup per card — index built once per library state change
    final index = ref.watch(genreIndexProvider);
    final genres = index.keys.toList()..sort();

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
        final tracks = index[genre] ?? [];
        final count = tracks.length;
        final colors = [
          [MudooTheme.accent, MudooTheme.secondaryAccent],
          [MudooTheme.secondaryAccent, MudooTheme.tertiaryAccent],
          [MudooTheme.tertiaryAccent, MudooTheme.accent],
          [MudooTheme.error, MudooTheme.accent],
        ];
        final colorPair = colors[i % colors.length];
        return GestureDetector(
          onTap: () {
            HapticService().tap();
            _showGenreTracks(genre, tracks, colorPair[0]);
          },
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

  Widget _buildArtistsTab(LibraryState libState, LibraryNotifier notifier) {
    final byArtist = notifier.byArtist;
    final artists = byArtist.keys.toList()..sort();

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

  Widget _buildAlbumsTab(LibraryState libState, LibraryNotifier notifier) {
    final byAlbum = notifier.byAlbum;
    final albums = byAlbum.keys.toList()..sort();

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

  // ═══════════════════════════════════════════════════════════
  // ONGLET: PLAYLISTS
  // ═══════════════════════════════════════════════════════════

  Widget _buildPlaylistsTab(LibraryState libState, List<Playlist> playlists) {
    final l10n = AppLocalizations.of(context);
    final favTracks = libState.tracks
        .where((t) => PlayHistoryService().isFavorite(t.id))
        .toList();

    final systemDefs = [
      (
        icon: Icons.add_box_rounded,
        color: Colors.teal,
        name: l10n.playlistRecentlyAdded,
        tracks: libState.tracks.reversed.take(50).toList(),
      ),
      (
        icon: Icons.history_rounded,
        color: Colors.deepPurple,
        name: l10n.playlistRecentlyPlayed,
        tracks: libState.tracks.take(30).toList(),
      ),
      (
        icon: Icons.trending_up_rounded,
        color: Colors.pink,
        name: l10n.playlistTopTracks,
        tracks: favTracks.isNotEmpty
            ? favTracks
            : libState.tracks.take(20).toList(),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        MudooTheme.spaceMd,
        MudooTheme.spaceSm,
        MudooTheme.spaceMd,
        96,
      ),
      children: [
        // ── Header ──────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(vertical: MudooTheme.spaceSm),
          child: Row(
            children: [
              Text(
                l10n.playlists,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: context.adaptiveText,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: MudooTheme.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                ),
                child: Text(
                  '${3 + playlists.length}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: MudooTheme.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  HapticService().tap();
                  _showCreatePlaylistDialog(l10n);
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: MudooTheme.accentGradient,
                    shape: BoxShape.circle,
                    boxShadow: MudooTheme.glowAccent,
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),

        // ── System Playlists ────────────────────────────────
        for (final s in systemDefs)
          _PlaylistTile(
            leading: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [s.color, s.color.withValues(alpha: 0.6)],
                ),
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
              child: Icon(s.icon, color: Colors.white, size: 26),
            ),
            title: s.name,
            subtitle: l10n.systemPlaylist,
            trailing: const Icon(
              Icons.more_vert_rounded,
              color: Colors.transparent,
            ),
            onTap: () {
              HapticService().tap();
              _playSystemPlaylist(s.tracks);
            },
          ),

        // ── Create New Playlist card ─────────────────────
        GestureDetector(
          onTap: () {
            HapticService().tap();
            _showCreatePlaylistDialog(l10n);
          },
          child: Container(
            margin: const EdgeInsets.only(top: MudooTheme.spaceSm),
            padding: const EdgeInsets.all(MudooTheme.spaceMd),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.orange.withValues(alpha: 0.2),
                  Colors.deepOrange.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
              border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.orange, Colors.deepOrange],
                    ),
                    borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  l10n.createNewPlaylist,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: context.adaptiveText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── User Playlists ──────────────────────────────────
        if (playlists.isNotEmpty) ...[
          const SizedBox(height: MudooTheme.spaceMd),
          Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  l10n.myPlaylists,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.adaptiveMutedText,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: MudooTheme.spaceSm),
          for (final playlist in playlists)
            _PlaylistTile(
              leading: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      MudooTheme.accent.withValues(alpha: 0.8),
                      MudooTheme.secondaryAccent.withValues(alpha: 0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                ),
                child: Center(
                  child: Text(
                    playlist.name.isNotEmpty
                        ? playlist.name[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                    ),
                  ),
                ),
              ),
              title: playlist.name,
              subtitle: playlist.isEmpty
                  ? l10n.playlistEmpty
                  : l10n.playlistSongsCount(playlist.trackCount),
              trailing: GestureDetector(
                onTap: () {
                  HapticService().tap();
                  _showPlaylistOptionsMenu(playlist, l10n);
                },
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    Icons.more_vert_rounded,
                    color: context.adaptiveMutedText,
                    size: 20,
                  ),
                ),
              ),
              onTap: () {
                HapticService().tap();
                if (playlist.isNotEmpty) _playPlaylist(playlist);
              },
            ),
        ],
      ],
    );
  }

  void _playSystemPlaylist(List<AudioTrack> tracks) {
    if (tracks.isEmpty) return;
    _play(tracks.first, tracks);
  }

  void _playPlaylist(Playlist playlist) {
    if (playlist.isEmpty) return;
    _play(playlist.tracks.first, playlist.tracks);
  }

  void _showCreatePlaylistDialog(AppLocalizations l10n) {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.adaptiveBackground,
        title: Text(
          l10n.newPlaylist,
          style: TextStyle(
            color: context.adaptiveText,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              style: TextStyle(color: context.adaptiveText),
              decoration: InputDecoration(
                labelText: l10n.playlistNameLabel,
                hintText: l10n.playlistNameHint,
                labelStyle: TextStyle(color: context.adaptiveMutedText),
                hintStyle: TextStyle(color: context.adaptiveMutedText),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: context.adaptiveOutline),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: MudooTheme.accent),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              style: TextStyle(color: context.adaptiveText),
              decoration: InputDecoration(
                labelText: l10n.playlistDescLabel,
                hintText: l10n.playlistDescHint,
                labelStyle: TextStyle(color: context.adaptiveMutedText),
                hintStyle: TextStyle(color: context.adaptiveMutedText),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: context.adaptiveOutline),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: MudooTheme.accent),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              l10n.cancel,
              style: TextStyle(color: context.adaptiveMutedText),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              await ref
                  .read(playlistProvider.notifier)
                  .create(name, description: descCtrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: MudooTheme.accent,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
  }

  void _showPlaylistOptionsMenu(Playlist playlist, AppLocalizations l10n) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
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
            Padding(
              padding: const EdgeInsets.all(MudooTheme.spaceMd),
              child: Text(
                playlist.name,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: context.adaptiveText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(
                Icons.drive_file_rename_outline_rounded,
                color: MudooTheme.accent,
              ),
              title: Text(
                l10n.renamePlaylist,
                style: TextStyle(color: context.adaptiveText),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _showRenamePlaylistDialog(playlist, l10n);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_rounded,
                color: MudooTheme.error,
              ),
              title: Text(
                l10n.deletePlaylist,
                style: const TextStyle(color: MudooTheme.error),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _showDeletePlaylistConfirm(playlist, l10n);
              },
            ),
            const SizedBox(height: MudooTheme.spaceMd),
          ],
        ),
      ),
    );
  }

  void _showRenamePlaylistDialog(Playlist playlist, AppLocalizations l10n) {
    final nameCtrl = TextEditingController(text: playlist.name);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.adaptiveBackground,
        title: Text(
          l10n.renamePlaylist,
          style: TextStyle(
            color: context.adaptiveText,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          style: TextStyle(color: context.adaptiveText),
          decoration: InputDecoration(
            labelText: l10n.playlistNameLabel,
            labelStyle: TextStyle(color: context.adaptiveMutedText),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: context.adaptiveOutline),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: MudooTheme.accent),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              l10n.cancel,
              style: TextStyle(color: context.adaptiveMutedText),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              await ref
                  .read(playlistProvider.notifier)
                  .rename(playlist.id, name);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: MudooTheme.accent,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.rename),
          ),
        ],
      ),
    );
  }

  void _showDeletePlaylistConfirm(Playlist playlist, AppLocalizations l10n) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.adaptiveBackground,
        title: Text(
          l10n.deletePlaylist,
          style: const TextStyle(
            color: MudooTheme.error,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          l10n.deletePlaylistConfirm(playlist.name),
          style: TextStyle(color: context.adaptiveText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              l10n.cancel,
              style: TextStyle(color: context.adaptiveMutedText),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              await ref.read(playlistProvider.notifier).delete(playlist.id);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: MudooTheme.error,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.delete),
          ),
        ],
      ),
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
                    onOverflowTap: () =>
                        _showTrackOverflowMenu(tracks[i], tracks),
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

  void _showGenreTracks(String genre, List<AudioTrack> tracks, Color accent) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: ctx.adaptiveBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: ctx.adaptiveOutline,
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
                          colors: [accent, accent.withValues(alpha: 0.7)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.queue_music_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            genre,
                            style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                              color: ctx.adaptiveText,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${tracks.length} morceau${tracks.length != 1 ? 'x' : ''}',
                            style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                              color: ctx.adaptiveMutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.play_circle_fill_rounded),
                      color: accent,
                      iconSize: 48,
                      onPressed: () {
                        if (tracks.isNotEmpty) {
                          _play(tracks.first, tracks);
                          Navigator.pop(ctx);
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
                      Navigator.pop(ctx);
                    },
                    onFavTap: () async {
                      await PlayHistoryService().toggleFavorite(tracks[i].id);
                    },
                    onOverflowTap: () =>
                        _showTrackOverflowMenu(tracks[i], tracks),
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

  /// Show track overflow menu with actions (play next, queue, favorite, delete, etc)
  void _showTrackOverflowMenu(AudioTrack track, List<AudioTrack> tracks) {
    showTrackOverflowMenu(
      context: context,
      track: track,
      onPlayNext: () {
        // Add track to play next (after current)
        final service = UnifiedAudioService.instance;
        final entity = AudioLibraryManager().convertToEntity(track);
        service.addNext(entity);
        HapticService().light();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${track.displayTitle} — Ajouté à la file'),
            backgroundColor: MudooTheme.accent,
            duration: const Duration(seconds: 2),
          ),
        );
      },
      onAddToQueue: () {
        // Add track to end of queue
        final service = UnifiedAudioService.instance;
        final entity = AudioLibraryManager().convertToEntity(track);
        service.addToQueue(entity);
        HapticService().light();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${track.displayTitle} — Ajouté à la file'),
            backgroundColor: MudooTheme.accent,
            duration: const Duration(seconds: 2),
          ),
        );
      },
      onToggleFavorite: () async {
        await PlayHistoryService().toggleFavorite(track.id);
        HapticService().light();
        setState(() {});
      },
      onEditMetadata: () {
        HapticService().tap();
        final entity = AudioLibraryManager().convertToEntity(track);
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => EditTrackScreen(
              track: entity.toSong(),
              onSave: (_) {
                // Recharger la bibliothèque pour refléter les nouvelles métadonnées.
                ref.read(libraryProvider.notifier).loadLibrary();
              },
            ),
          ),
        );
      },
      onDeletePermanently: () async {
        // Hard-delete from device — confirmation already shown in overflow menu
        try {
          final deleted = await AudioLibraryManager().deleteTrack(
            track.id,
            deleteFromDisk: true,
          );
          if (deleted && mounted) {
            HapticService().action();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fichier supprimé définitivement'),
                backgroundColor: MudooTheme.surfaceVariant,
              ),
            );
          } else if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Erreur lors de la suppression'),
                backgroundColor: MudooTheme.error,
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Erreur lors de la suppression'),
                backgroundColor: MudooTheme.error,
              ),
            );
          }
        }
      },
    );
  }

  // ── Multi-select helpers ─────────────────────────────────────────────

  void _enterSelectionMode(String trackId) {
    HapticService().action();
    setState(() {
      _isSelectionMode = true;
      _selectedTrackIds.add(trackId);
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedTrackIds.clear();
    });
  }

  void _toggleTrackSelection(String trackId) {
    setState(() {
      if (_selectedTrackIds.contains(trackId)) {
        _selectedTrackIds.remove(trackId);
        if (_selectedTrackIds.isEmpty) _isSelectionMode = false;
      } else {
        _selectedTrackIds.add(trackId);
      }
    });
  }

  void _toggleSelectAll() {
    final libState = ref.read(libraryProvider);
    final all = libState.tracks.map((t) => t.id).toSet();
    setState(() {
      if (_selectedTrackIds.length == all.length) {
        _selectedTrackIds.clear();
      } else {
        _selectedTrackIds
          ..clear()
          ..addAll(all);
      }
    });
  }

  Future<void> _deleteSelectedPermanently() async {
    if (_selectedTrackIds.isEmpty) return;

    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.adaptiveSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        ),
        title: Text(
          l10n.deleteFromDevice,
          style: TextStyle(color: context.adaptiveText),
        ),
        content: Text(
          l10n.deleteFromDeviceDesc,
          style: TextStyle(color: context.adaptiveMutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: MudooTheme.error,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.deleteFromDevice),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final ids = Set<String>.from(_selectedTrackIds);
    _exitSelectionMode();
    int deleted = 0;
    for (final id in ids) {
      final ok = await AudioLibraryManager().deleteTrack(
        id,
        deleteFromDisk: true,
      );
      if (ok) deleted++;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$deleted ${AppLocalizations.of(context).deleteFromDevice}',
        ),
        backgroundColor: MudooTheme.surfaceVariant,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSortMenu() {
    final l10n = AppLocalizations.of(context);
    // Sort option definitions: (label, value, icon)
    final sortOptions = [
      (
        label: l10n.sortByTitle,
        value: 'title',
        icon: Icons.sort_by_alpha_rounded,
      ),
      (label: l10n.sortByArtist, value: 'artist', icon: Icons.person_rounded),
      (label: l10n.sortByAlbum, value: 'album', icon: Icons.album_rounded),
      (
        label: l10n.sortByDuration,
        value: 'duration',
        icon: Icons.timer_rounded,
      ),
      (
        label: l10n.sortByDate,
        value: 'date',
        icon: Icons.calendar_today_rounded,
      ),
      (
        label: l10n.sortByGenre,
        value: 'genre',
        icon: Icons.queue_music_rounded,
      ),
      (
        label: l10n.sortByYear,
        value: 'year',
        icon: Icons.calendar_month_rounded,
      ),
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          decoration: BoxDecoration(
            color: context.adaptiveBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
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
              // Title
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: MudooTheme.spaceMd,
                ),
                child: Row(
                  children: [
                    Text(
                      l10n.sortBy,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: context.adaptiveText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    // Active sort badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: MudooTheme.accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(
                          MudooTheme.radiusFull,
                        ),
                        border: Border.all(
                          color: MudooTheme.accent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            sortOptions
                                .firstWhere(
                                  (o) => o.value == _sortBy,
                                  orElse: () => sortOptions.first,
                                )
                                .label,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: MudooTheme.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _sortAscending
                                ? Icons.arrow_upward_rounded
                                : Icons.arrow_downward_rounded,
                            color: MudooTheme.accent,
                            size: 12,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Sort options list
              ...sortOptions.map((opt) {
                final isSelected = _sortBy == opt.value;
                return ListTile(
                  leading: Icon(
                    opt.icon,
                    color: isSelected
                        ? MudooTheme.accent
                        : context.adaptiveMutedText,
                    size: 22,
                  ),
                  title: Text(
                    opt.label,
                    style: TextStyle(
                      color: isSelected
                          ? MudooTheme.accent
                          : context.adaptiveText,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.normal,
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(
                          Icons.check_rounded,
                          color: MudooTheme.accent,
                          size: 20,
                        )
                      : null,
                  onTap: () {
                    HapticService().tap();
                    setState(() => _sortBy = opt.value);
                    Navigator.pop(ctx);
                  },
                );
              }),
              // Divider
              Divider(
                height: 1,
                thickness: 1,
                color: context.adaptiveOutline.withValues(alpha: 0.5),
                indent: MudooTheme.spaceMd,
                endIndent: MudooTheme.spaceMd,
              ),
              // Direction toggle
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  MudooTheme.spaceMd,
                  MudooTheme.spaceMd,
                  MudooTheme.spaceMd,
                  MudooTheme.spaceLg,
                ),
                child: Row(
                  children: [
                    Text(
                      l10n.sortDirection,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: context.adaptiveMutedText,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const Spacer(),
                    _SortDirectionToggle(
                      ascending: _sortAscending,
                      labelAsc: l10n.sortAsc,
                      labelDesc: l10n.sortDesc,
                      onChanged: (asc) {
                        HapticService().tap();
                        setSheetState(() {});
                        setState(() => _sortAscending = asc);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<AudioTrack> _sortTracks(List<AudioTrack> tracks) {
    final list = List<AudioTrack>.from(tracks);
    int cmp(Comparable a, Comparable b) =>
        _sortAscending ? a.compareTo(b) : b.compareTo(a);

    switch (_sortBy) {
      case 'artist':
        list.sort((a, b) => cmp(a.artist, b.artist));
      case 'album':
        list.sort((a, b) => cmp(a.album, b.album));
      case 'duration':
        list.sort((a, b) => cmp(a.durationMs, b.durationMs));
      case 'date':
        list.sort((a, b) {
          final da = a.lastModified ?? DateTime.fromMillisecondsSinceEpoch(0);
          final db = b.lastModified ?? DateTime.fromMillisecondsSinceEpoch(0);
          return _sortAscending ? da.compareTo(db) : db.compareTo(da);
        });
      case 'genre':
        list.sort((a, b) => cmp(a.genre ?? '', b.genre ?? ''));
      case 'year':
        list.sort((a, b) => cmp(a.year ?? 0, b.year ?? 0));
      default:
        list.sort((a, b) => cmp(a.displayTitle, b.displayTitle));
    }
    return list;
  }

  void _play(AudioTrack track, List<AudioTrack> queue) {
    HapticService().action();
    PlaybackNavigation.playAndOpenNowPlaying(context, track, queue);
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
// SORT DIRECTION TOGGLE
// ═══════════════════════════════════════════════════════════════

class _SortDirectionToggle extends StatelessWidget {
  final bool ascending;
  final String labelAsc;
  final String labelDesc;
  final ValueChanged<bool> onChanged;

  const _SortDirectionToggle({
    required this.ascending,
    required this.labelAsc,
    required this.labelDesc,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(color: context.adaptiveOutline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(
            context,
            label: labelAsc,
            selected: ascending,
            onTap: () => onChanged(true),
          ),
          _btn(
            context,
            label: labelDesc,
            selected: !ascending,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }

  Widget _btn(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? MudooTheme.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd - 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : context.adaptiveMutedText,
            fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// PLAYLIST TILE WIDGET
// ═══════════════════════════════════════════════════════════════

class _PlaylistTile extends StatelessWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  const _PlaylistTile({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: MudooTheme.spaceSm),
        padding: const EdgeInsets.symmetric(
          horizontal: MudooTheme.spaceSm,
          vertical: MudooTheme.spaceSm,
        ),
        decoration: BoxDecoration(
          color: context.adaptiveSurface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
          border: Border.all(
            color: context.adaptiveOutline.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            leading,
            const SizedBox(width: MudooTheme.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: context.adaptiveText,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: context.adaptiveMutedText,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            trailing,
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
  final Color? iconColor;

  const _FuturisticIconBtn({
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.iconColor,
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
          child: Icon(
            icon,
            color: iconColor ?? context.adaptiveTextOnSurface,
            size: 20,
          ),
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
  final VoidCallback? onLongPress;
  final VoidCallback onFavTap;
  final VoidCallback? onOverflowTap;
  final bool isFav;
  final bool isSelected;

  const _LibraryTrackTile({
    required this.track,
    required this.onTap,
    this.onLongPress,
    required this.onFavTap,
    this.onOverflowTap,
    required this.isFav,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: MudooTheme.spaceSm),
        padding: const EdgeInsets.all(MudooTheme.spaceSm),
        decoration: BoxDecoration(
          color: isSelected
              ? MudooTheme.accent.withValues(alpha: 0.12)
              : context.adaptiveSurface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
          border: Border.all(
            color: isSelected
                ? MudooTheme.accent.withValues(alpha: 0.5)
                : context.adaptiveOutline.withValues(alpha: 0.5),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            // Cover
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: MudooTheme.accentGradient,
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                child: track.albumArtPath != null
                    ? Image.file(
                        File(track.albumArtPath!),
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.music_note_rounded,
                          color: context.adaptiveText,
                          size: 24,
                        ),
                      )
                    : Icon(
                        Icons.music_note_rounded,
                        color: context.adaptiveText,
                        size: 24,
                      ),
              ),
            ),
            const SizedBox(width: MudooTheme.spaceSm),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.displayTitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.adaptiveText,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          track.artist,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: context.adaptiveMutedText),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (track.language != null && track.language!.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: MudooTheme.accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            track.language!,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: MudooTheme.accent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      Text(
                        track.formattedDuration,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: context.adaptiveMutedText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Fav button
            GestureDetector(
              onTap: onFavTap,
              child: Padding(
                padding: const EdgeInsets.all(MudooTheme.spaceSm),
                child: Icon(
                  isFav
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isFav ? MudooTheme.error : context.adaptiveMutedText,
                  size: 20,
                ),
              ),
            ),
            // Overflow / selection indicator
            if (isSelected)
              const Padding(
                padding: EdgeInsets.all(MudooTheme.spaceSm),
                child: Icon(
                  Icons.check_circle_rounded,
                  color: MudooTheme.accent,
                  size: 22,
                ),
              )
            else
              GestureDetector(
                onTap: onOverflowTap,
                child: Padding(
                  padding: const EdgeInsets.all(MudooTheme.spaceSm),
                  child: Icon(
                    Icons.more_vert_rounded,
                    color: context.adaptiveMutedText,
                    size: 22,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// cspell:disable
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/bluetooth_audio_service.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/play_history_service.dart';
import '../../core/services/startup_scan_policy_service.dart';
import '../../localization/app_localizations.dart';
import '../../models/audio_track.dart';
import '../../providers/library_provider.dart';
import '../../ui/navigation/playback_navigation.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';
import '../../models/playlist_model.dart';
import '../../providers/quick_playlists_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../core/services/widget_settings_service.dart';
import 'playlist_detail_screen.dart';
import 'playlists_screen.dart';
import 'statistics_screen.dart';
import '../../ui/widgets/common/music_player_widget.dart';
import '../../ui/widgets/common/quick_actions_widget.dart';
import 'equalizer_screen.dart';
import 'search_screen.dart';

/// ============================================
/// HOME SCREEN - MUDOO
/// ============================================

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  String _selectedGenre = 'Tous';
  int _selectedMood = 0;

  final List<String> _staticGenres = [
    'Tous',
    'Compas',
    'Zouk',
    'Gospel',
    'Rap',
    'R&B',
    'Techno',
    'Afrobeat',
    'Jazz',
    'Classique',
  ];

  final List<Map<String, dynamic>> _moods = [
    {'name': 'Energie', 'icon': Icons.bolt_rounded, 'color': Colors.orange},
    {
      'name': 'Focus',
      'icon': Icons.self_improvement_rounded,
      'color': Colors.blue,
    },
    {'name': 'Chill', 'icon': Icons.spa_rounded, 'color': Colors.green},
    {
      'name': 'Sport',
      'icon': Icons.fitness_center_rounded,
      'color': Colors.red,
    },
    {
      'name': 'Soirée',
      'icon': Icons.celebration_rounded,
      'color': Colors.purple,
    },
  ];

  late AnimationController _headerAnimationController;
  late Animation<double> _headerFadeAnimation;

  @override
  void initState() {
    super.initState();
    _headerAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _headerFadeAnimation = CurvedAnimation(
      parent: _headerAnimationController,
      curve: Curves.easeOut,
    );
    _headerAnimationController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final notifier = ref.read(libraryProvider.notifier);
      await notifier.loadLibrary();
      if (!mounted) return;

      final hasLibraryData = !ref.read(libraryProvider).isEmpty;
      final shouldAutoScan = await StartupScanPolicyService.instance
          .shouldAutoScan(hasLibraryData: hasLibraryData);

      if (mounted && shouldAutoScan) {
        await notifier.scanMusic();
      }
    });
  }

  @override
  void dispose() {
    _headerAnimationController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    HapticService().action();
    await ref.read(libraryProvider.notifier).scanMusic();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final libState = ref.watch(libraryProvider);

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      extendBodyBehindAppBar: true,
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        color: MudooTheme.accent,
        backgroundColor: context.adaptiveSurface,
        displacement: 80,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Animated Header
            SliverToBoxAdapter(
              child: FadeTransition(
                opacity: _headerFadeAnimation,
                child: _buildFuturisticHeader(l10n),
              ),
            ),

            // Search Bar
            SliverToBoxAdapter(child: _buildSearchBar(l10n)),

            // Quick Stats
            if (!libState.isEmpty)
              SliverToBoxAdapter(child: _buildQuickStats(libState)),

            // Scan Progress
            if (libState.isScanning)
              SliverToBoxAdapter(child: _buildScanProgress(libState)),

            // Scan CTA (empty state)
            if (libState.isEmpty && !libState.isScanning)
              SliverToBoxAdapter(child: _buildScanCTA(l10n)),

            // Main Content
            if (!libState.isEmpty) ...[
              // Quick Actions
              SliverToBoxAdapter(child: _buildQuickActions(libState)),

              // Dashboard Stats
              SliverToBoxAdapter(child: _buildDashboardStats()),

              // Mood Selector
              SliverToBoxAdapter(child: _buildMoodSelector()),

              // Genre Chips
              SliverToBoxAdapter(child: _buildGenreChips(libState)),

              // Recently Played
              SliverToBoxAdapter(
                child: _buildSectionHeader(
                  l10n.recentlyPlayed,
                  Icons.history_rounded,
                  onSeeAll: () => _openSection(
                    title: l10n.recentlyPlayed,
                    icon: Icons.history_rounded,
                    color: MudooTheme.accent,
                    tracks: _resolveRecentTracks(libState),
                  ),
                ),
              ),
              SliverToBoxAdapter(child: _buildRecentSection(libState)),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),

              // AI Recommendations
              SliverToBoxAdapter(
                child: _buildSectionHeader(
                  'Recommandé pour vous',
                  Icons.auto_awesome_rounded,
                  onSeeAll: () => _openSection(
                    title: 'Recommandé pour vous',
                    icon: Icons.auto_awesome_rounded,
                    color: MudooTheme.accent,
                    tracks: _resolveAIRecommendations(libState),
                  ),
                  accentColor: MudooTheme.accent,
                ),
              ),
              SliverToBoxAdapter(child: _buildAIRecommendations(libState)),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),

              // Top Played
              SliverToBoxAdapter(
                child: _buildSectionHeader(
                  'Top écoutées',
                  Icons.trending_up_rounded,
                  onSeeAll: () => _openSection(
                    title: 'Top écoutées',
                    icon: Icons.trending_up_rounded,
                    color: MudooTheme.accent,
                    tracks: _resolveTopPlayedTracks(libState),
                  ),
                ),
              ),
              SliverToBoxAdapter(child: _buildTopPlayedSection(libState)),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),

              // Favorites
              SliverToBoxAdapter(
                child: _buildSectionHeader(
                  l10n.favorites,
                  Icons.favorite_rounded,
                  onSeeAll: () => _openSection(
                    title: l10n.favorites,
                    icon: Icons.favorite_rounded,
                    color: Colors.red,
                    tracks: _resolveFavoriteTracks(libState),
                  ),
                ),
              ),
              SliverToBoxAdapter(child: _buildFavoritesSection(libState)),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),

              // Quick Playlists
              SliverToBoxAdapter(
                child: _buildSectionHeader(
                  'Playlists rapides',
                  Icons.playlist_play_rounded,
                  onSeeAll: () {
                    HapticService().tap();
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const PlaylistsScreen(),
                      ),
                    );
                  },
                ),
              ),
              SliverToBoxAdapter(child: _buildQuickPlaylists(libState)),

              // Active Widgets
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
              SliverToBoxAdapter(child: _buildActiveWidgets()),

              // Bottom Spacing
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ],
        ),
      ),
    );
  }

  // ── SCAN PROGRESS ─────────────────────────────────────────

  Widget _buildScanProgress(LibraryState s) {
    final pct = s.totalCount > 0 ? s.scannedCount / s.totalCount : null;
    final pctInt = pct != null ? (pct * 100).round() : null;
    final isDiscovery = s.totalCount == 0;

    return Container(
      margin: const EdgeInsets.fromLTRB(
        MudooTheme.spaceMd,
        0,
        MudooTheme.spaceMd,
        MudooTheme.spaceSm,
      ),
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      decoration: BoxDecoration(
        color: MudooTheme.accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(color: MudooTheme.accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Indicateur circulaire : indéterminé en phase découverte,
              // déterminé avec % en phase extraction
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  value: pct,
                  strokeWidth: 2.5,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    MudooTheme.accent,
                  ),
                  backgroundColor: context.adaptiveOutline,
                ),
              ),
              const SizedBox(width: MudooTheme.spaceSm),
              // Message de statut
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.scanMessage ??
                          AppLocalizations.of(context).scanningInProgress,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: MudooTheme.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (!isDiscovery && s.totalCount > 0) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${s.scannedCount} / ${s.totalCount} fichiers  •  ${s.foundCount > 0 ? '${s.foundCount} piste${s.foundCount > 1 ? 's' : ''}' : ''}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: context.adaptiveMutedText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: MudooTheme.spaceSm),
              // Badge pourcentage
              if (pctInt != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: MudooTheme.accentGradient,
                    borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                    boxShadow: MudooTheme.glowAccent,
                  ),
                  child: Text(
                    '$pctInt %',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: context.adaptiveText,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              else
                // Phase découverte : badge animé "Découverte…"
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: MudooTheme.accent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                    border: Border.all(
                      color: MudooTheme.accent.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    AppLocalizations.of(context).discovering,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: MudooTheme.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          if (pct != null) ...[
            const SizedBox(height: MudooTheme.spaceSm),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                backgroundColor: context.adaptiveOutline,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  MudooTheme.accent,
                ),
                minHeight: 5,
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '$pctInt % — ${s.foundCount > 0 ? '${s.foundCount} piste${s.foundCount > 1 ? 's' : ''} trouvée${s.foundCount > 1 ? 's' : ''}' : ''}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.adaptiveMutedText,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── SCAN CTA ──────────────────────────────────────────────

  Widget _buildScanCTA(AppLocalizations l10n) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: MudooTheme.spaceMd),
      padding: const EdgeInsets.all(MudooTheme.spaceLg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            MudooTheme.accent.withValues(alpha: 0.15),
            MudooTheme.secondaryAccent.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        border: Border.all(color: MudooTheme.accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: MudooTheme.accentGradient,
              shape: BoxShape.circle,
              boxShadow: MudooTheme.glowAccent,
            ),
            child: Icon(
              Icons.library_music_rounded,
              color: context.adaptiveText,
              size: 36,
            ),
          ),
          const SizedBox(height: MudooTheme.spaceMd),
          Text(
            AppLocalizations.of(context).emptyLibrary,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: context.adaptiveText,
            ),
          ),
          const SizedBox(height: MudooTheme.spaceSm),
          Text(
            AppLocalizations.of(context).emptyLibraryDesc,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: context.adaptiveMutedText),
          ),
          const SizedBox(height: MudooTheme.spaceLg),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                HapticService().action();
                ref.read(libraryProvider.notifier).scanMusic();
              },
              icon: const Icon(Icons.search_rounded),
              label: Text(AppLocalizations.of(context).scanMusic),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── GENRE CHIPS ───────────────────────────────────────────

  Widget _buildGenreChips(LibraryState libState) {
    final notifier = ref.read(libraryProvider.notifier);
    final dynamicGenres = notifier.allGenres;
    final genres = [
      'Tous',
      ...dynamicGenres.isEmpty ? _staticGenres.skip(1) : dynamicGenres,
    ];

    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: genres.length,
        separatorBuilder: (_, __) => const SizedBox(width: MudooTheme.spaceSm),
        itemBuilder: (context, i) {
          final g = genres[i];
          final selected = _selectedGenre == g;
          return GestureDetector(
            onTap: () {
              HapticService().tap();
              setState(() => _selectedGenre = g);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                gradient: selected ? MudooTheme.accentGradient : null,
                color: selected ? null : context.adaptiveSurface,
                borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                border: Border.all(
                  color: selected
                      ? Colors.transparent
                      : context.adaptiveOutline,
                ),
                boxShadow: selected ? MudooTheme.glowAccent : null,
              ),
              child: Center(
                child: Text(
                  g,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: selected
                        ? context.adaptiveText
                        : context.adaptiveMutedText,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── SECTION HEADER ────────────────────────────────────────

  Widget _buildSectionHeader(
    String title,
    IconData icon, {
    VoidCallback? onSeeAll,
    Color? accentColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: (accentColor ?? MudooTheme.accent).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 16,
              color: accentColor ?? MudooTheme.accent,
            ),
          ),
          const SizedBox(width: MudooTheme.spaceSm),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: context.adaptiveText,
            ),
          ),
          const Spacer(),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              child: Text(
                AppLocalizations.of(context).seeAll,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: MudooTheme.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── RECENT SECTION ────────────────────────────────────────

  Widget _buildRecentSection(LibraryState libState) {
    final recentIds = PlayHistoryService().recentTrackIds;
    List<AudioTrack> tracks;

    if (recentIds.isEmpty) {
      tracks = libState.tracks.take(6).toList();
    } else {
      final byId = {for (final t in libState.tracks) t.id: t};
      tracks = recentIds
          .map((id) => byId[id])
          .whereType<AudioTrack>()
          .take(6)
          .toList();
      if (tracks.isEmpty) tracks = libState.tracks.take(6).toList();
    }

    if (tracks.isEmpty) {
      return _buildEmptyChip('Aucune musique récente');
    }

    return SizedBox(
      height: 160,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: tracks.length,
        separatorBuilder: (_, __) => const SizedBox(width: MudooTheme.spaceMd),
        itemBuilder: (_, i) => _TrackCard(
          track: tracks[i],
          onTap: () => _playTrack(tracks[i], tracks),
        ),
      ),
    );
  }

  // ── TOP PLAYED SECTION ────────────────────────────────────

  Widget _buildTopPlayedSection(LibraryState libState) {
    final mostPlayed = PlayHistoryService().getMostPlayed(limit: 5);
    List<AudioTrack> tracks;

    if (mostPlayed.isEmpty) {
      tracks = libState.tracks.take(5).toList();
    } else {
      final byId = {for (final t in libState.tracks) t.id: t};
      tracks = mostPlayed
          .map((s) => byId[s.trackId])
          .whereType<AudioTrack>()
          .toList();
      if (tracks.isEmpty) tracks = libState.tracks.take(5).toList();
    }

    if (tracks.isEmpty) return _buildEmptyChip('Aucune écoute enregistrée');

    final filtered = _selectedGenre == 'Tous'
        ? tracks
        : tracks
              .where(
                (t) =>
                    (t.genre ?? '').toLowerCase() ==
                    _selectedGenre.toLowerCase(),
              )
              .toList();

    return Column(
      children: (filtered.isEmpty ? tracks : filtered)
          .take(5)
          .toList()
          .asMap()
          .entries
          .map((e) {
            final i = e.key;
            final t = e.value;
            final playCount = PlayHistoryService().getPlayCount(t.id);
            return _TrackListTile(
              rank: i + 1,
              track: t,
              playCount: playCount,
              onTap: () => _playTrack(t, libState.tracks),
            );
          })
          .toList(),
    );
  }

  // ── FAVORITES SECTION ─────────────────────────────────────

  Widget _buildFavoritesSection(LibraryState libState) {
    final favIds = PlayHistoryService().favoriteTrackIds;
    final byId = {for (final t in libState.tracks) t.id: t};
    final favs = favIds
        .map((id) => byId[id])
        .whereType<AudioTrack>()
        .take(4)
        .toList();

    if (favs.isEmpty) {
      return _buildEmptyChip('Aucun favori — appuyez sur ♥ pour en ajouter');
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: MudooTheme.spaceSm,
        mainAxisSpacing: MudooTheme.spaceSm,
        childAspectRatio: 1.6,
      ),
      itemCount: favs.length,
      itemBuilder: (_, i) =>
          _FavCard(track: favs[i], onTap: () => _playTrack(favs[i], favs)),
    );
  }

  // ── EMPTY STATE ───────────────────────────────────────────

  Widget _buildEmptyChip(String msg) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
      ),
      child: Text(
        msg,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: context.adaptiveMutedText),
        textAlign: TextAlign.center,
      ),
    );
  }

  // ── ACTIONS ───────────────────────────────────────────────

  void _playTrack(AudioTrack track, List<AudioTrack> queue) {
    HapticService().action();
    PlaybackNavigation.playAndOpenNowPlaying(context, track, queue);
  }

  // ── "VOIR TOUT" HELPERS ───────────────────────────────────

  void _openSection({
    required String title,
    required IconData icon,
    required Color color,
    required List<AudioTrack> tracks,
  }) {
    HapticService().tap();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PlaylistDetailScreen(
          title: title,
          icon: icon,
          color: color,
          tracks: tracks,
        ),
      ),
    );
  }

  List<AudioTrack> _resolveRecentTracks(LibraryState libState) {
    final recentIds = PlayHistoryService().recentTrackIds;
    if (recentIds.isEmpty) return libState.tracks;
    final byId = {for (final t in libState.tracks) t.id: t};
    final tracks = recentIds
        .map((id) => byId[id])
        .whereType<AudioTrack>()
        .toList();
    return tracks.isEmpty ? libState.tracks : tracks;
  }

  List<AudioTrack> _resolveTopPlayedTracks(LibraryState libState) {
    final mostPlayed = PlayHistoryService().getMostPlayed(limit: 100);
    if (mostPlayed.isEmpty) return libState.tracks;
    final byId = {for (final t in libState.tracks) t.id: t};
    final tracks = mostPlayed
        .map((s) => byId[s.trackId])
        .whereType<AudioTrack>()
        .toList();
    return tracks.isEmpty ? libState.tracks : tracks;
  }

  List<AudioTrack> _resolveFavoriteTracks(LibraryState libState) {
    final favIds = PlayHistoryService().favoriteTrackIds;
    if (favIds.isEmpty) return const [];
    final byId = {for (final t in libState.tracks) t.id: t};
    return favIds.map((id) => byId[id]).whereType<AudioTrack>().toList();
  }

  List<AudioTrack> _resolveAIRecommendations(LibraryState libState) {
    // Recommandations basées sur le top écouté + un sample aléatoire de la
    // bibliothèque, en évitant les doublons. Reste fonctionnel même sans
    // historique (fallback = shuffle de la library).
    final byId = {for (final t in libState.tracks) t.id: t};
    final topIds = PlayHistoryService()
        .getMostPlayed(limit: 20)
        .map((s) => s.trackId)
        .toList();

    final seen = <String>{};
    final result = <AudioTrack>[];

    for (final id in topIds) {
      final t = byId[id];
      if (t != null && seen.add(t.id)) result.add(t);
    }

    final pool = [...libState.tracks]..shuffle();
    for (final t in pool) {
      if (result.length >= 40) break;
      if (seen.add(t.id)) result.add(t);
    }
    return result;
  }

  // ═══════════════════════════════════════════════════════════
  // NEW FUTURISTIC WIDGETS
  // ═══════════════════════════════════════════════════════════

  Widget _buildFuturisticHeader(AppLocalizations l10n) {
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
                    Icons.play_arrow_rounded,
                    color: context.adaptiveText,
                    size: 28,
                  ),
                ),
                const SizedBox(width: MudooTheme.spaceSm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mudoo',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: context.adaptiveText,
                            letterSpacing: 1.2,
                          ),
                    ),
                    Text(
                      AppLocalizations.of(context).yourMusicUniverse,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.adaptiveMutedText,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                _FuturisticIconBtn(
                  icon: Icons.equalizer_rounded,
                  onTap: () {
                    HapticService().tap();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const EqualizerScreen(),
                      ),
                    );
                  },
                  tooltip: l10n.equalizer,
                ),
                const SizedBox(width: 8),
                ValueListenableBuilder<bool>(
                  valueListenable: BluetoothAudioService().isConnectedNotifier,
                  builder: (context, isConnected, child) {
                    return _FuturisticIconBtn(
                      icon: isConnected
                          ? Icons.bluetooth_connected_rounded
                          : Icons.bluetooth_rounded,
                      onTap: () {
                        HapticService().tap();
                        _showBluetoothDevices();
                      },
                      isActive: isConnected,
                      tooltip: 'Bluetooth',
                    );
                  },
                ),
                const SizedBox(width: 8),
                _FuturisticIconBtn(
                  icon: Icons.notifications_outlined,
                  onTap: () => HapticService().tap(),
                  tooltip: 'Notifications',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
                  child: GestureDetector(
                    onTap: () {
                      HapticService().tap();
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const SearchScreen(),
                        ),
                      );
                    },
                    child: Text(
                      AppLocalizations.of(context).searchHint,
                      style: TextStyle(
                        color: context.adaptiveMutedText,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: MudooTheme.accentGradient,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.mic_rounded,
                    color: context.adaptiveText,
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickStats(LibraryState libState) {
    final totalTracks = libState.tracks.length;
    final totalDuration = libState.tracks.fold<int>(
      0,
      (sum, t) => sum + t.durationMs,
    );
    final hours = (totalDuration / 3600000).toStringAsFixed(1);
    final playCount = PlayHistoryService().totalPlayCount;

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceSm,
      ),
      child: Row(
        children: [
          _StatCard(
            value: '$totalTracks',
            label: AppLocalizations.of(context).tracks,
            icon: Icons.music_note_rounded,
          ),
          const SizedBox(width: 8),
          _StatCard(
            value: '${hours}h',
            label: AppLocalizations.of(context).musicListening,
            icon: Icons.schedule_rounded,
          ),
          const SizedBox(width: 8),
          _StatCard(
            value: '$playCount',
            label: AppLocalizations.of(context).listenCount,
            icon: Icons.play_circle_fill_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(LibraryState libState) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
      child: Row(
        children: [
          Expanded(
            child: _QuickActionBtn(
              icon: Icons.shuffle_rounded,
              label: AppLocalizations.of(context).shuffle,
              onTap: () {
                HapticService().action();
                if (libState.tracks.isNotEmpty) {
                  final shuffled = [...libState.tracks]..shuffle();
                  PlaybackNavigation.playAndOpenNowPlaying(
                    context,
                    shuffled.first,
                    shuffled,
                  );
                }
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _QuickActionBtn(
              icon: Icons.play_arrow_rounded,
              label: AppLocalizations.of(context).play,
              onTap: () {
                HapticService().action();
                if (libState.tracks.isNotEmpty) {
                  PlaybackNavigation.playAndOpenNowPlaying(
                    context,
                    libState.tracks.first,
                    libState.tracks,
                  );
                }
              },
              isPrimary: true,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _QuickActionBtn(
              icon: Icons.smart_toy_rounded,
              label: AppLocalizations.of(context).smartMix,
              onTap: () {
                HapticService().action();
                if (libState.tracks.isEmpty) return;
                final mix = [...libState.tracks]..shuffle();
                PlaybackNavigation.playAndOpenNowPlaying(
                  context,
                  mix.first,
                  mix,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── DASHBOARD STATS ───────────────────────────────────────

  Widget _buildDashboardStats() {
    final data = ref.watch(dashboardProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header with "See all" → StatisticsScreen
          Row(
            children: [
              const Icon(
                Icons.bar_chart_rounded,
                color: MudooTheme.accent,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                'Votre activité',
                style: TextStyle(
                  color: context.adaptiveText,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  HapticService().tap();
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const StatisticsScreen(),
                    ),
                  );
                },
                child: const Text(
                  'Voir tout',
                  style: TextStyle(
                    color: MudooTheme.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: MudooTheme.spaceSm),
          // 4 stat cards
          Row(
            children: [
              Expanded(
                child: _DashStatCard(
                  icon: Icons.headphones_rounded,
                  value: data.formattedListeningTime,
                  label: 'Temps',
                  color: MudooTheme.accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DashStatCard(
                  icon: Icons.music_note_rounded,
                  value: '${data.totalPlays}',
                  label: 'Lectures',
                  color: MudooTheme.secondaryAccent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DashStatCard(
                  icon: Icons.local_fire_department_rounded,
                  value: '${data.currentStreak}j',
                  label: 'Série',
                  color: const Color(0xFFFF7043),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DashStatCard(
                  icon: Icons.play_circle_outline_rounded,
                  value: '${data.sessionsCount}',
                  label: 'Sessions',
                  color: const Color(0xFF00E5FF),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMoodSelector() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: MudooTheme.spaceMd),
      height: 90,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
        itemCount: _moods.length,
        itemBuilder: (context, index) {
          final mood = _moods[index];
          final isSelected = _selectedMood == index;
          return GestureDetector(
            onTap: () {
              HapticService().tap();
              setState(() => _selectedMood = index);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          (mood['color'] as Color).withValues(alpha: 0.8),
                          (mood['color'] as Color),
                        ],
                      )
                    : null,
                color: isSelected ? null : context.adaptiveSurface,
                borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
                border: Border.all(
                  color: isSelected
                      ? (mood['color'] as Color).withValues(alpha: 0.5)
                      : context.adaptiveOutline,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: (mood['color'] as Color).withValues(
                            alpha: 0.3,
                          ),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    mood['icon'] as IconData,
                    color: isSelected ? Colors.white : mood['color'] as Color,
                    size: 28,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    mood['name'] as String,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: isSelected
                          ? Colors.white
                          : context.adaptiveMutedText,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAIRecommendations(LibraryState libState) {
    final recommendations = _resolveAIRecommendations(
      libState,
    ).take(5).toList();

    if (recommendations.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 100,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
        itemCount: recommendations.length,
        itemBuilder: (context, index) {
          final track = recommendations[index];
          return Container(
            width: 280,
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  context.adaptiveSurface,
                  context.adaptiveSurface.withValues(alpha: 0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
              border: Border.all(
                color: MudooTheme.accent.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        MudooTheme.accent.withValues(alpha: 0.8),
                        MudooTheme.secondaryAccent,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                  ),
                  child: const Icon(
                    Icons.music_note_rounded,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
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
                      Text(
                        track.artist,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: context.adaptiveMutedText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: 12,
                            color: MudooTheme.accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            AppLocalizations.of(context).basedOnYourTaste,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: MudooTheme.accent),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _playTrack(track, recommendations),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      gradient: MudooTheme.accentGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildActiveWidgets() {
    return ValueListenableBuilder<Map<String, bool>>(
      valueListenable: WidgetSettingsService.widgetStates,
      builder: (context, states, _) {
        final showQuick = states[WidgetSettingsService.idQuickActions] ?? false;
        final showFull = states[WidgetSettingsService.idPlayerFull] ?? false;
        final showMini = states[WidgetSettingsService.idPlayerMini] ?? false;

        if (!showQuick && !showFull && !showMini) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showFull) ...[
                const SizedBox(height: 8),
                const MusicPlayerWidget(variant: PlayerWidgetVariant.full),
              ],
              if (showMini) ...[
                const SizedBox(height: 8),
                const MusicPlayerWidget(variant: PlayerWidgetVariant.mini),
              ],
              if (showQuick) ...[
                const SizedBox(height: 8),
                const QuickActionsWidget(),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickPlaylists(LibraryState libState) {
    final l10n = AppLocalizations.of(context);
    // quickPlaylistsProvider rebuilds on library changes + play/fav events
    final quick = ref.watch(quickPlaylistsProvider);

    final staticItems = [
      _QuickPlaylistItem(
        name: l10n.playlistRecentlyAdded,
        icon: Icons.new_releases_rounded,
        color: Colors.green,
        tracks: quick.recentlyAdded,
      ),
      _QuickPlaylistItem(
        name: l10n.neverPlayed,
        icon: Icons.visibility_off_rounded,
        color: Colors.orange,
        tracks: quick.neverPlayed,
      ),
      _QuickPlaylistItem(
        name: l10n.moreThanFiveMin,
        icon: Icons.timer_rounded,
        color: Colors.blue,
        tracks: quick.longTracks,
      ),
      _QuickPlaylistItem(
        name: l10n.favorites,
        icon: Icons.favorite_rounded,
        color: Colors.red,
        tracks: quick.favorites,
      ),
    ];

    final userItems = quick.userPlaylists
        .take(4)
        .map(
          (p) => _QuickPlaylistItem(
            name: p.name,
            icon: Icons.playlist_play_rounded,
            color: MudooTheme.accent,
            tracks: p.tracks,
            userPlaylist: p,
          ),
        )
        .toList();

    final allItems = [...staticItems, ...userItems];

    return SizedBox(
      height: 110,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
        itemCount: allItems.length,
        itemBuilder: (context, index) {
          final item = allItems[index];
          final color = item.color;
          return GestureDetector(
            onTap: () {
              HapticService().tap();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PlaylistDetailScreen(
                    title: item.name,
                    icon: item.icon,
                    color: item.color,
                    tracks: item.tracks,
                    userPlaylist: item.userPlaylist,
                  ),
                ),
              );
            },
            child: Container(
              width: 140,
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.all(16),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(item.icon, color: color, size: 28),
                  const Spacer(),
                  Text(
                    item.name,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: context.adaptiveText,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
/// Modèle interne pour un item de la section "Playlists rapides".
// ─────────────────────────────────────────────────────────────────────────────
class _QuickPlaylistItem {
  final String name;
  final IconData icon;
  final Color color;
  final List<AudioTrack> tracks;
  final Playlist? userPlaylist;

  const _QuickPlaylistItem({
    required this.name,
    required this.icon,
    required this.color,
    required this.tracks,
    this.userPlaylist,
  });
}

extension on _HomeScreenState {
  void _showBluetoothDevices() {
    final btService = BluetoothAudioService();
    btService.startScan();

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
              AppLocalizations.of(context).bluetoothDevices,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: context.adaptiveText,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: StreamBuilder<List<BluetoothDevice>>(
                stream: btService.devicesStream,
                initialData: btService.devices,
                builder: (context, snapshot) {
                  final devices = snapshot.data ?? [];
                  if (devices.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return ListView.builder(
                    itemCount: devices.length,
                    itemBuilder: (context, index) {
                      final device = devices[index];
                      return ListTile(
                        leading: const Icon(
                          Icons.headphones_rounded,
                          color: MudooTheme.accent,
                        ),
                        title: Text(
                          device.name,
                          style: TextStyle(color: context.adaptiveText),
                        ),
                        subtitle: Text(
                          device.isA2dpDevice ? 'Audio' : 'Autre',
                          style: TextStyle(color: context.adaptiveMutedText),
                        ),
                        trailing: device.bonded
                            ? const Icon(
                                Icons.bluetooth_connected,
                                color: MudooTheme.accent,
                              )
                            : null,
                        onTap: () async {
                          HapticService().tap();
                          await btService.connect(device);
                          if (context.mounted) Navigator.pop(context);
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackCard extends StatelessWidget {
  final AudioTrack track;
  final VoidCallback onTap;

  const _TrackCard({required this.track, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 130,
        padding: const EdgeInsets.all(MudooTheme.spaceSm),
        decoration: BoxDecoration(
          color: context.adaptiveSurface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(color: context.adaptiveOutline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              height: 80,
              decoration: BoxDecoration(
                gradient: MudooTheme.accentGradient,
                borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
              ),
              child: Icon(
                Icons.music_note_rounded,
                color: context.adaptiveText,
                size: 32,
              ),
            ),
            const SizedBox(height: MudooTheme.spaceSm),
            Text(
              track.displayTitle,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: context.adaptiveText,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              track.artist,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.adaptiveMutedText,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackListTile extends StatelessWidget {
  final int rank;
  final AudioTrack track;
  final int playCount;
  final VoidCallback onTap;

  const _TrackListTile({
    required this.rank,
    required this.track,
    required this.playCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: MudooTheme.spaceSm),
        padding: const EdgeInsets.all(MudooTheme.spaceSm),
        decoration: BoxDecoration(
          color: rank == 1
              ? MudooTheme.accent.withValues(alpha: 0.1)
              : context.adaptiveSurface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(
            color: rank == 1
                ? MudooTheme.accent.withValues(alpha: 0.3)
                : context.adaptiveOutline,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '#$rank',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: rank <= 3
                      ? MudooTheme.accent
                      : context.adaptiveMutedText,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Container(
              width: 40,
              height: 40,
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
            const SizedBox(width: MudooTheme.spaceSm),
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
                  Text(
                    track.artist,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: context.adaptiveMutedText,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (playCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: context.adaptiveSurfaceVariant,
                  borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                ),
                child: Text(
                  '$playCount×',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: MudooTheme.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FuturisticIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool isActive;

  const _FuturisticIconBtn({
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.isActive = false,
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
            gradient: isActive ? MudooTheme.accentGradient : null,
            color: isActive
                ? null
                : context.adaptiveSurface.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            border: Border.all(
              color: isActive
                  ? MudooTheme.accent
                  : context.adaptiveOutline.withValues(alpha: 0.5),
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: MudooTheme.accent.withValues(alpha: 0.3),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: Icon(
            icon,
            color: isActive
                ? context.adaptiveText
                : context.adaptiveTextOnSurface,
            size: 20,
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;

  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: context.adaptiveSurface.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(
            color: context.adaptiveOutline.withValues(alpha: 0.3),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: MudooTheme.accent, size: 20),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: context.adaptiveText,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.adaptiveMutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  const _QuickActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          gradient: isPrimary ? MudooTheme.accentGradient : null,
          color: isPrimary ? null : context.adaptiveSurface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
          border: Border.all(
            color: isPrimary ? Colors.transparent : context.adaptiveOutline,
          ),
          boxShadow: isPrimary
              ? [
                  BoxShadow(
                    color: MudooTheme.accent.withValues(alpha: 0.4),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isPrimary
                  ? context.adaptiveText
                  : context.adaptiveTextOnSurface,
              size: 18,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: isPrimary
                      ? context.adaptiveText
                      : context.adaptiveMutedText,
                  fontWeight: isPrimary ? FontWeight.w700 : FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavCard extends StatelessWidget {
  final AudioTrack track;
  final VoidCallback onTap;

  const _FavCard({required this.track, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(MudooTheme.spaceSm),
        decoration: BoxDecoration(
          color: context.adaptiveSurface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(color: MudooTheme.error.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [MudooTheme.error, MudooTheme.accent],
                ),
                borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: MudooTheme.accent,
                size: 16,
              ),
            ),
            const SizedBox(width: MudooTheme.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    track.displayTitle,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: context.adaptiveText,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    track.artist,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: context.adaptiveMutedText,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Dashboard stat card ──────────────────────────────────────

class _DashStatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _DashStatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.18), width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: context.adaptiveText,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            label,
            style: TextStyle(
              color: context.adaptiveText.withValues(alpha: 0.55),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

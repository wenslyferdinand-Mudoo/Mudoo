import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/play_history_service.dart';
import '../../localization/app_localizations.dart';
import '../../models/audio_track.dart';
import '../../providers/library_provider.dart';
import '../../services/audio_library_manager.dart';
import '../../ui/theme/app_theme.dart';
import 'now_playing_screen.dart';

/// ============================================
/// HOME SCREEN - MUDOO
/// ============================================

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _selectedGenre = 'Tous';
  final List<String> _staticGenres = [
    'Tous',
    'Compas',
    'Zouk',
    'Gospel',
    'Rap',
    'R&B',
    'Techno',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final notifier = ref.read(libraryProvider.notifier);
      await notifier.loadLibrary();
      // Auto-scan si la bibliothèque est vide après chargement du cache
      if (mounted && ref.read(libraryProvider).isEmpty) {
        notifier.scanMusic();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final libState = ref.watch(libraryProvider);

    return Scaffold(
      backgroundColor: MudooTheme.background,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(l10n)),
            if (libState.isScanning)
              SliverToBoxAdapter(child: _buildScanProgress(libState)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: MudooTheme.spaceMd,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (libState.isEmpty && !libState.isScanning)
                      _buildScanCTA(l10n)
                    else ...[
                      _buildGenreChips(libState),
                      const SizedBox(height: MudooTheme.spaceLg),
                      _buildSectionHeader(
                        l10n.recentlyPlayed,
                        Icons.history_rounded,
                      ),
                      const SizedBox(height: MudooTheme.spaceMd),
                      _buildRecentSection(libState),
                      const SizedBox(height: MudooTheme.spaceLg),
                      _buildSectionHeader(
                        'Top écoutées',
                        Icons.trending_up_rounded,
                      ),
                      const SizedBox(height: MudooTheme.spaceMd),
                      _buildTopPlayedSection(libState),
                      const SizedBox(height: MudooTheme.spaceLg),
                      _buildSectionHeader(
                        l10n.favorites,
                        Icons.favorite_rounded,
                      ),
                      const SizedBox(height: MudooTheme.spaceMd),
                      _buildFavoritesSection(libState),
                    ],
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── HEADER ────────────────────────────────────────────────

  Widget _buildHeader(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MudooTheme.spaceMd,
        MudooTheme.spaceMd,
        MudooTheme.spaceMd,
        MudooTheme.spaceSm,
      ),
      child: Row(
        children: [
          // Logo
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: MudooTheme.accentGradient,
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              boxShadow: MudooTheme.glowAccent,
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              color: MudooTheme.onBackground,
            ),
          ),
          const SizedBox(width: MudooTheme.spaceSm),
          Text(
            'Mudoo',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: MudooTheme.onBackground,
              letterSpacing: 1,
            ),
          ),
          const Spacer(),
          _HeaderIconBtn(
            icon: Icons.search_rounded,
            onTap: () => HapticService().tap(),
          ),
          const SizedBox(width: 4),
          _HeaderIconBtn(
            icon: Icons.notifications_outlined,
            onTap: () => HapticService().tap(),
          ),
          const SizedBox(width: 4),
          _HeaderIconBtn(
            icon: Icons.refresh_rounded,
            onTap: () {
              HapticService().action();
              ref.read(libraryProvider.notifier).scanMusic();
            },
            tooltip: 'Rescanner',
          ),
        ],
      ),
    );
  }

  // ── SCAN PROGRESS ─────────────────────────────────────────

  Widget _buildScanProgress(LibraryState s) {
    final pct = s.totalCount > 0 ? s.scannedCount / s.totalCount : null;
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
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(MudooTheme.accent),
                ),
              ),
              const SizedBox(width: MudooTheme.spaceSm),
              Expanded(
                child: Text(
                  s.scanMessage ?? 'Scan en cours...',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: MudooTheme.accent),
                ),
              ),
              if (s.totalCount > 0)
                Text(
                  '${s.scannedCount}/${s.totalCount}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: MudooTheme.onSurfaceMuted,
                  ),
                ),
            ],
          ),
          if (pct != null) ...[
            const SizedBox(height: MudooTheme.spaceSm),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: pct,
                backgroundColor: MudooTheme.outline,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  MudooTheme.accent,
                ),
                minHeight: 3,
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
            child: const Icon(
              Icons.library_music_rounded,
              color: MudooTheme.onBackground,
              size: 36,
            ),
          ),
          const SizedBox(height: MudooTheme.spaceMd),
          Text(
            'Bibliothèque vide',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: MudooTheme.onBackground,
            ),
          ),
          const SizedBox(height: MudooTheme.spaceSm),
          Text(
            'Scannez votre appareil pour découvrir\ntoute votre collection musicale',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: MudooTheme.onSurfaceMuted),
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
              label: const Text('Scanner ma musique'),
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
      height: 36,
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                gradient: selected ? MudooTheme.accentGradient : null,
                color: selected ? null : MudooTheme.surface,
                borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                border: Border.all(
                  color: selected ? Colors.transparent : MudooTheme.outline,
                ),
                boxShadow: selected ? MudooTheme.glowAccent : null,
              ),
              child: Text(
                g,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected
                      ? MudooTheme.onBackground
                      : MudooTheme.onSurfaceMuted,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── SECTION HEADER ────────────────────────────────────────

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: MudooTheme.accent),
        const SizedBox(width: MudooTheme.spaceSm),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: MudooTheme.onBackground,
          ),
        ),
      ],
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
        color: MudooTheme.surface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
      ),
      child: Text(
        msg,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: MudooTheme.onSurfaceMuted),
        textAlign: TextAlign.center,
      ),
    );
  }

  // ── ACTIONS ───────────────────────────────────────────────

  void _playTrack(AudioTrack track, List<AudioTrack> queue) {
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
}

// ============================================================
// REUSABLE WIDGETS
// ============================================================

class _HeaderIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  const _HeaderIconBtn({required this.icon, required this.onTap, this.tooltip});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: MudooTheme.surface,
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            border: Border.all(color: MudooTheme.outline),
          ),
          child: Icon(icon, color: MudooTheme.onSurface, size: 20),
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
          color: MudooTheme.surface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(color: MudooTheme.outline),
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
              child: const Icon(
                Icons.music_note_rounded,
                color: MudooTheme.onBackground,
                size: 32,
              ),
            ),
            const SizedBox(height: MudooTheme.spaceSm),
            Text(
              track.displayTitle,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: MudooTheme.onBackground,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              track.artist,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: MudooTheme.onSurfaceMuted,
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
              : MudooTheme.surface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(
            color: rank == 1
                ? MudooTheme.accent.withValues(alpha: 0.3)
                : MudooTheme.outline,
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
                      : MudooTheme.onSurfaceMuted,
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
              child: const Icon(
                Icons.music_note_rounded,
                color: MudooTheme.onBackground,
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
                      color: MudooTheme.onBackground,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    track.artist,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: MudooTheme.onSurfaceMuted,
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
                  color: MudooTheme.surfaceVariant,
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
          color: MudooTheme.surface,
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
                color: MudooTheme.onBackground,
                size: 18,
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
                      color: MudooTheme.onBackground,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    track.artist,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: MudooTheme.onSurfaceMuted,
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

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
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _sortBy = 'title';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(libraryProvider.notifier).loadLibrary();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final libState = ref.watch(libraryProvider);

    return Scaffold(
      backgroundColor: MudooTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(l10n, libState),
            _buildSearchBar(),
            _buildTabBar(),
            if (libState.isScanning) _buildScanBanner(libState),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildAllTab(libState),
                  _buildGenreTab(libState),
                  _buildArtistsTab(libState),
                  _buildAlbumsTab(libState),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── HEADER ────────────────────────────────────────────────

  Widget _buildHeader(AppLocalizations l10n, LibraryState libState) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MudooTheme.spaceMd,
        MudooTheme.spaceMd,
        MudooTheme.spaceSm,
        0,
      ),
      child: Row(
        children: [
          Text(
            l10n.library,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: MudooTheme.onBackground,
            ),
          ),
          const SizedBox(width: MudooTheme.spaceSm),
          if (libState.trackCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: MudooTheme.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
              ),
              child: Text(
                '${libState.trackCount}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: MudooTheme.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const Spacer(),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded, color: MudooTheme.onSurface),
            color: MudooTheme.surfaceElevated,
            onSelected: (v) => setState(() => _sortBy = v),
            itemBuilder: (_) => [
              _sortItem('title', 'Titre', Icons.sort_by_alpha_rounded),
              _sortItem('artist', 'Artiste', Icons.person_rounded),
              _sortItem('album', 'Album', Icons.album_rounded),
              _sortItem('duration', 'Durée', Icons.timer_rounded),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            color: MudooTheme.onSurface,
            tooltip: 'Rescanner',
            onPressed: () {
              HapticService().tap();
              ref.read(libraryProvider.notifier).scanMusic();
            },
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _sortItem(String value, String label, IconData icon) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: _sortBy == value ? MudooTheme.accent : MudooTheme.onSurface,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: _sortBy == value
                  ? MudooTheme.accent
                  : MudooTheme.onBackground,
              fontWeight: _sortBy == value
                  ? FontWeight.w700
                  : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  // ── SEARCH BAR ────────────────────────────────────────────

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      child: TextField(
        controller: _searchCtrl,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: MudooTheme.onBackground),
        decoration: InputDecoration(
          hintText: 'Rechercher titre, artiste, album...',
          hintStyle: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: MudooTheme.onSurfaceMuted),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: MudooTheme.onSurfaceMuted,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: MudooTheme.onSurfaceMuted,
                  ),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          filled: true,
          fillColor: MudooTheme.surface,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 0,
            horizontal: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            borderSide: const BorderSide(color: MudooTheme.accent, width: 1.5),
          ),
        ),
        onChanged: (v) => setState(() => _searchQuery = v),
      ),
    );
  }

  // ── TAB BAR ───────────────────────────────────────────────

  Widget _buildTabBar() {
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
        labelStyle: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold),
        unselectedLabelStyle: Theme.of(context).textTheme.labelMedium,
        labelColor: MudooTheme.onBackground,
        unselectedLabelColor: MudooTheme.onSurfaceMuted,
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(text: 'Tous'),
          Tab(text: 'Genres'),
          Tab(text: 'Artistes'),
          Tab(text: 'Albums'),
        ],
      ),
    );
  }

  // ── SCAN BANNER ───────────────────────────────────────────

  Widget _buildScanBanner(LibraryState s) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        MudooTheme.spaceMd,
        MudooTheme.spaceSm,
        MudooTheme.spaceMd,
        0,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceSm,
      ),
      decoration: BoxDecoration(
        color: MudooTheme.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(color: MudooTheme.accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(MudooTheme.accent),
            ),
          ),
          const SizedBox(width: MudooTheme.spaceSm),
          Expanded(
            child: Text(
              s.scanMessage ?? 'Scan en cours…',
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: MudooTheme.accent),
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
        message: 'Bibliothèque vide',
        subMessage:
            'Utilisez le bouton Rescanner pour analyser vos fichiers audio',
      );
    }
    if (tracks.isEmpty) {
      return _buildEmptyState(
        icon: Icons.search_off_rounded,
        message: 'Aucun résultat',
        subMessage: 'Aucune musique pour « $_searchQuery »',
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
        isFav: PlayHistoryService().isFavorite(tracks[i].id),
      ),
    );
  }

  Widget _buildGenreTab(LibraryState libState) {
    final notifier = ref.read(libraryProvider.notifier);
    final genres = notifier.allGenres;

    if (genres.isEmpty) {
      return _buildEmptyState(
        icon: Icons.category_rounded,
        message: 'Aucun genre détecté',
        subMessage: 'Les genres seront extraits des métadonnées lors du scan',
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
        final count = notifier.getByGenre(genre).length;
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
                    color: MudooTheme.onBackground,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '$count morceau${count != 1 ? 'x' : ''}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: MudooTheme.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildArtistsTab(LibraryState libState) {
    final notifier = ref.read(libraryProvider.notifier);
    final byArtist = notifier.byArtist;
    final artists = byArtist.keys.toList()..sort();

    if (artists.isEmpty) {
      return _buildEmptyState(
        icon: Icons.person_rounded,
        message: 'Aucun artiste trouvé',
        subMessage: 'Scannez votre bibliothèque pour lister les artistes',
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
            color: MudooTheme.surface,
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            border: Border.all(color: MudooTheme.outline),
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
                  style: const TextStyle(
                    color: MudooTheme.onBackground,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            title: Text(
              artist,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: MudooTheme.onBackground,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              '${tracks.length} morceau${tracks.length != 1 ? 'x' : ''}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: MudooTheme.onSurfaceMuted,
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

  Widget _buildAlbumsTab(LibraryState libState) {
    final notifier = ref.read(libraryProvider.notifier);
    final byAlbum = notifier.byAlbum;
    final albums = byAlbum.keys.toList()..sort();

    if (albums.isEmpty) {
      return _buildEmptyState(
        icon: Icons.album_rounded,
        message: 'Aucun album détecté',
        subMessage: 'Les albums seront organisés automatiquement',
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
              color: MudooTheme.surface,
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              border: Border.all(color: MudooTheme.outline),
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
                  child: const Center(
                    child: Icon(
                      Icons.album_rounded,
                      color: MudooTheme.onBackground,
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
                              color: MudooTheme.onBackground,
                              fontWeight: FontWeight.w600,
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tracks.first.artist,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: MudooTheme.onSurfaceMuted,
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
              decoration: const BoxDecoration(
                color: MudooTheme.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: MudooTheme.onSurfaceMuted),
            ),
            const SizedBox(height: MudooTheme.spaceMd),
            Text(
              message,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: MudooTheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: MudooTheme.spaceSm),
            Text(
              subMessage,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: MudooTheme.onSurfaceMuted),
              textAlign: TextAlign.center,
            ),
          ],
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: MudooTheme.spaceSm),
        padding: const EdgeInsets.symmetric(
          horizontal: MudooTheme.spaceSm,
          vertical: MudooTheme.spaceSm,
        ),
        decoration: BoxDecoration(
          color: MudooTheme.surface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(color: MudooTheme.outline),
        ),
        child: Row(
          children: [
            // Cover
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: MudooTheme.accentGradient,
                borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
              ),
              child: const Icon(
                Icons.music_note_rounded,
                color: MudooTheme.onBackground,
                size: 22,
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
                      color: MudooTheme.onBackground,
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
                              ?.copyWith(color: MudooTheme.onSurfaceMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        track.formattedDuration,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: MudooTheme.onSurfaceMuted,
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
                  color: isFav ? MudooTheme.error : MudooTheme.onSurfaceMuted,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// cspell:disable
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/haptic_service.dart';
import '../../localization/app_localizations.dart';
import '../../models/audio_track.dart';
import '../../models/track_entity.dart';
import '../../models/playlist_model.dart';
import '../../providers/playlist_provider.dart';
import '../../services/unified_audio_service.dart';
import '../../ui/navigation/playback_navigation.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';
import '../../ui/widgets/common/playing_indicator.dart';
import '../../ui/widgets/common/track_artwork_widget.dart';

// ─────────────────────────────────────────────────────────────────────────────
/// Écran de détail d'une playlist (système ou utilisateur).
/// Affiche la liste des pistes et permet la lecture + gestion.
// ─────────────────────────────────────────────────────────────────────────────
class PlaylistDetailScreen extends ConsumerStatefulWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<AudioTrack> tracks;
  final Playlist? userPlaylist;

  const PlaylistDetailScreen({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.tracks,
    this.userPlaylist,
  });

  @override
  ConsumerState<PlaylistDetailScreen> createState() =>
      _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<PlaylistDetailScreen> {
  List<AudioTrack> _displayTracks = [];

  @override
  void initState() {
    super.initState();
    _displayTracks = List<AudioTrack>.from(widget.tracks);
  }

  // ── Playback ──────────────────────────────────────────────
  Future<void> _playAll({bool shuffle = false}) async {
    if (_displayTracks.isEmpty) return;
    HapticService().action();
    final queue = shuffle
        ? (List<AudioTrack>.from(_displayTracks)..shuffle())
        : List<AudioTrack>.from(_displayTracks);
    await PlaybackNavigation.playAndOpenNowPlaying(context, queue.first, queue);
  }

  Future<void> _playTrack(AudioTrack track) async {
    HapticService().tap();
    await PlaybackNavigation.playAndOpenNowPlaying(
      context,
      track,
      _displayTracks,
    );
  }

  // ── User-playlist track removal ───────────────────────────
  Future<void> _removeTrack(AudioTrack track) async {
    if (widget.userPlaylist == null) return;
    await ref
        .read(playlistProvider.notifier)
        .removeTrack(widget.userPlaylist!.id, track.id);
    if (mounted) {
      setState(() => _displayTracks.removeWhere((t) => t.id == track.id));
    }
  }

  // ── Track menu (user playlists only) ─────────────────────
  void _showTrackMenu(
    BuildContext context,
    AppLocalizations l10n,
    AudioTrack track,
  ) {
    HapticService().tap();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.adaptiveSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MudooTheme.radiusXl),
        ),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(MudooTheme.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.adaptiveOutline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: MudooTheme.spaceMd),
            Text(
              track.displayTitle,
              style: TextStyle(
                color: context.adaptiveText,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: MudooTheme.spaceMd),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
              leading: const Icon(
                Icons.delete_rounded,
                color: MudooTheme.error,
              ),
              title: Text(
                l10n.removeFromPlaylist,
                style: const TextStyle(color: MudooTheme.error),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _removeTrack(track);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // Live-sync user playlist tracks with provider
    if (widget.userPlaylist != null) {
      final playlists = ref.watch(playlistProvider);
      final updated = playlists.firstWhere(
        (p) => p.id == widget.userPlaylist!.id,
        orElse: () => widget.userPlaylist!,
      );
      _displayTracks = List<AudioTrack>.from(updated.tracks);
    }

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildAppBar(context, l10n),
          if (_displayTracks.isEmpty)
            SliverFillRemaining(child: _buildEmptyState(context, l10n))
          else ...[
            _buildActionButtons(context, l10n),
            _buildTrackList(context, l10n),
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ],
      ),
    );
  }

  // ── App bar with gradient header ──────────────────────────
  Widget _buildAppBar(BuildContext context, AppLocalizations l10n) {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: context.adaptiveBackground,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios_rounded, color: context.adaptiveText),
        onPressed: () => Navigator.of(context).pop(),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          color: context.adaptiveBackground,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 56),
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color,
                ),
                child: Icon(widget.icon, color: Colors.white, size: 34),
              ),
              const SizedBox(height: 10),
              Text(
                widget.title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: context.adaptiveText,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.playlistSongsCount(_displayTracks.length),
                style: TextStyle(
                  color: context.adaptiveMutedText,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Play All + Shuffle buttons ────────────────────────────
  Widget _buildActionButtons(BuildContext context, AppLocalizations l10n) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MudooTheme.spaceMd,
          vertical: MudooTheme.spaceMd,
        ),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.color,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                  ),
                ),
                onPressed: _playAll,
                icon: const Icon(Icons.play_arrow_rounded, size: 22),
                label: Text(
                  l10n.playAll,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: MudooTheme.spaceSm),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: widget.color,
                  side: BorderSide(color: widget.color.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                  ),
                ),
                onPressed: () => _playAll(shuffle: true),
                icon: const Icon(Icons.shuffle_rounded, size: 20),
                label: Text(
                  l10n.shuffle,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Track list ────────────────────────────────────────────
  Widget _buildTrackList(BuildContext context, AppLocalizations l10n) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) =>
            _buildTrackTile(context, l10n, _displayTracks[index], index),
        childCount: _displayTracks.length,
      ),
    );
  }

  Widget _buildTrackTile(
    BuildContext context,
    AppLocalizations l10n,
    AudioTrack track,
    int index,
  ) {
    return ListTile(
      key: const Key('favorites_list_item'),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: 4,
      ),
      leading: SizedBox(
        width: 46,
        height: 46,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
          child: Stack(
            fit: StackFit.expand,
            children: [
              TrackArtwork(
                trackId: track.id,
                albumArtPath: track.albumArtPath,
                size: 46,
                borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
                placeholder: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: widget.color.withValues(alpha: 0.15),
                  ),
                  child: _iconFallback(),
                ),
              ),
              // Animated bars over the artwork while this track is the
              // one playing — same contract as the library tiles.
              CurrentTrackPlayingOverlay(trackId: track.id),
            ],
          ),
        ),
      ),
      title: UnifiedAudioService.isInitialized
          ? ValueListenableBuilder<TrackEntity?>(
              valueListenable: UnifiedAudioService.instance.currentTrack,
              builder: (context, current, _) =>
                  _trackTitle(context, track, current?.id == track.id),
            )
          : _trackTitle(context, track, false),
      subtitle: Text(
        '${track.artist} \u2022 ${track.formattedDuration}',
        style: TextStyle(color: context.adaptiveMutedText, fontSize: 12),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: widget.userPlaylist != null
          ? GestureDetector(
              onTap: () => _showTrackMenu(context, l10n, track),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  Icons.more_vert_rounded,
                  color: context.adaptiveMutedText,
                  size: 18,
                ),
              ),
            )
          : null,
      onTap: () => _playTrack(track),
    );
  }

  Widget _trackTitle(BuildContext context, AudioTrack track, bool current) =>
      Text(
        track.displayTitle,
        style: TextStyle(
          color: current ? widget.color : context.adaptiveText,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );

  Widget _iconFallback() =>
      Icon(Icons.music_note_rounded, color: widget.color, size: 22);

  // ── Empty state ───────────────────────────────────────────
  Widget _buildEmptyState(BuildContext context, AppLocalizations l10n) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            widget.icon,
            size: 64,
            color: widget.color.withValues(alpha: 0.35),
          ),
          const SizedBox(height: MudooTheme.spaceMd),
          Text(
            l10n.playlistEmpty,
            style: TextStyle(
              color: context.adaptiveMutedText,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

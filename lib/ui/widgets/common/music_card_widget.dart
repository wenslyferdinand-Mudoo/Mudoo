import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// ============================================
/// MUSIC CARD WIDGET - MUDOO
/// ============================================
/// Carte de musique réutilisable pour listes et grilles
/// Affiche cover, titre, artiste et actions rapides

class MusicCard extends StatelessWidget {
  final String? coverUrl;
  final String title;
  final String artist;
  final String? album;
  final int? playCount;
  final bool isFavorite;
  final bool isPlaying;
  final VoidCallback? onTap;
  final VoidCallback? onPlay;
  final VoidCallback? onFavorite;
  final VoidCallback? onMore;

  const MusicCard({
    super.key,
    this.coverUrl,
    required this.title,
    required this.artist,
    this.album,
    this.playCount,
    this.isFavorite = false,
    this.isPlaying = false,
    this.onTap,
    this.onPlay,
    this.onFavorite,
    this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: MudooTheme.surface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: isPlaying
              ? Border.all(color: MudooTheme.accent, width: 2)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover section
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: MudooTheme.accentGradient,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(MudooTheme.radiusMd),
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.music_note_rounded,
                        size: 48,
                        color: MudooTheme.onBackground.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ),
                // Playing indicator
                if (isPlaying)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: MudooTheme.accent,
                        borderRadius: BorderRadius.circular(
                          MudooTheme.radiusSm,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildWaveBars(),
                          const SizedBox(width: 4),
                          Text(
                            'PLAYING',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: MudooTheme.onBackground,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Play count badge
                if (playCount != null && playCount! > 0)
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: MudooTheme.background.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(
                          MudooTheme.radiusSm,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.play_arrow_rounded,
                            size: 12,
                            color: MudooTheme.tertiaryAccent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatPlayCount(playCount!),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: MudooTheme.onBackground),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Overlay with actions on hover (simplified for tap)
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(MudooTheme.radiusMd),
                      ),
                      onTap: onPlay,
                      child: Center(
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: MudooTheme.accent,
                            shape: BoxShape.circle,
                            boxShadow: MudooTheme.glowAccent,
                          ),
                          child: Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: MudooTheme.onBackground,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Info section
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: MudooTheme.onBackground,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    artist,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: MudooTheme.onSurfaceMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (album != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      album!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: MudooTheme.onSurfaceMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaveBars() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildWaveBar(0.6),
        const SizedBox(width: 2),
        _buildWaveBar(0.9),
        const SizedBox(width: 2),
        _buildWaveBar(0.5),
      ],
    );
  }

  Widget _buildWaveBar(double height) {
    return Container(
      width: 2,
      height: 8 * height,
      decoration: BoxDecoration(
        color: MudooTheme.onBackground,
        borderRadius: BorderRadius.circular(1),
      ),
    );
  }

  String _formatPlayCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}

/// Music card for list view
class MusicListTile extends StatelessWidget {
  final String title;
  final String artist;
  final String? album;
  final String? duration;
  final bool isPlaying;
  final bool isFavorite;
  final VoidCallback? onTap;
  final VoidCallback? onFavorite;
  final VoidCallback? onMore;

  const MusicListTile({
    super.key,
    required this.title,
    required this.artist,
    this.album,
    this.duration,
    this.isPlaying = false,
    this.isFavorite = false,
    this.onTap,
    this.onFavorite,
    this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceXs,
      ),
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          gradient: MudooTheme.accentGradient,
          borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
          boxShadow: isPlaying ? MudooTheme.glowAccent : null,
        ),
        child: Center(
          child: Icon(
            isPlaying ? Icons.equalizer_rounded : Icons.music_note_rounded,
            color: MudooTheme.onBackground,
            size: 20,
          ),
        ),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontWeight: isPlaying ? FontWeight.bold : FontWeight.w500,
          color: isPlaying ? MudooTheme.accent : MudooTheme.onBackground,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        album != null && album!.isNotEmpty ? '$artist • $album' : artist,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: MudooTheme.onSurfaceMuted),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (duration != null)
            Text(
              duration!,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: MudooTheme.onSurfaceMuted,
              ),
            ),
          if (onFavorite != null)
            IconButton(
              icon: Icon(
                isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: 20,
              ),
              color: isFavorite ? MudooTheme.error : MudooTheme.onSurfaceMuted,
              onPressed: onFavorite,
            ),
          IconButton(
            icon: const Icon(Icons.more_vert_rounded, size: 20),
            color: MudooTheme.onSurfaceMuted,
            onPressed: onMore,
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

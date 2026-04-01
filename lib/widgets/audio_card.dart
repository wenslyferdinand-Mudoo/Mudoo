import 'package:flutter/material.dart';
import '../models/audio_model.dart';
import '../core/utils.dart';

/// Widget de carte pour afficher une chanson
/// Utilisé dans les listes de chansons, playlists, etc.
class AudioCard extends StatelessWidget {
  final Song song;
  final VoidCallback? onTap;
  final VoidCallback? onPlay;
  final VoidCallback? onMoreOptions;
  final VoidCallback? onFavorite;
  final bool showAlbumArt;
  final bool showArtist;
  final bool showDuration;
  final bool showPlayCount;
  final bool isPlaying;
  final bool isFavorite;
  final double? width;
  final double? height;

  const AudioCard({
    super.key,
    required this.song,
    this.onTap,
    this.onPlay,
    this.onMoreOptions,
    this.onFavorite,
    this.showAlbumArt = true,
    this.showArtist = true,
    this.showDuration = true,
    this.showPlayCount = false,
    this.isPlaying = false,
    this.isFavorite = false,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final cardHeight = height ?? 80.0;

    return Card(
      elevation: isPlaying ? 8 : 4,
      color: isPlaying ? const Color(0xFF3D3D5C) : const Color(0xFF2D2D44),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isPlaying
            ? const BorderSide(color: Color(0xFF6C5CE7), width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: width,
          height: cardHeight,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Album Art
              if (showAlbumArt) ...[
                _buildAlbumArt(),
                const SizedBox(width: 12),
              ],

              // Song Info
              Expanded(child: _buildSongInfo()),

              // Actions
              _buildActions(),
            ],
          ),
        ),
      ),
    );
  }

  /// Construire l'image de l'album
  Widget _buildAlbumArt() {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: const Color(0xFF1C1C2E),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Placeholder ou image
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              color: AppUtils.getGenreColor(song.genre).withValues(alpha: 0.3),
              child: Icon(
                AppUtils.getGenreIcon(song.genre),
                color: AppUtils.getGenreColor(song.genre),
                size: 28,
              ),
            ),
          ),

          // Indicateur de lecture
          if (isPlaying)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.black.withValues(alpha: 0.5),
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Construire les informations de la chanson
  Widget _buildSongInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Title
        Text(
          song.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),

        const SizedBox(height: 4),

        // Artist and other info
        Row(
          children: [
            if (showArtist) ...[
              Expanded(
                child: Text(
                  song.artist,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],

            if (showDuration && showArtist)
              const Text(
                ' • ',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),

            if (showDuration)
              Text(
                AppUtils.formatDuration(song.duration),
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),

            if (showPlayCount) ...[
              const Text(
                ' • ',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              Text(
                '${song.playCount}',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ],
        ),

        // Rating
        if (song.rating > 0) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.star,
                color: AppUtils.getRatingColor(song.rating),
                size: 12,
              ),
              const SizedBox(width: 2),
              Text(
                song.rating.toStringAsFixed(1),
                style: TextStyle(
                  color: AppUtils.getRatingColor(song.rating),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// Construire les boutons d'action
  Widget _buildActions() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Favorite button
        if (onFavorite != null)
          IconButton(
            onPressed: onFavorite,
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? Colors.red : Colors.white70,
              size: 20,
            ),
            splashRadius: 20,
          ),
        // Play/Pause button
        if (onPlay != null)
          IconButton(
            onPressed: onPlay,
            icon: Icon(
              isPlaying ? Icons.pause : Icons.play_arrow,
              color: const Color(0xFF6C5CE7),
              size: 28,
            ),
            splashRadius: 24,
          ),
        // More options button
        if (onMoreOptions != null)
          IconButton(
            onPressed: onMoreOptions,
            icon: const Icon(Icons.more_vert, color: Colors.white70, size: 20),
            splashRadius: 20,
          ),
      ],
    );
  }
}

/// Version compacte de la carte audio pour les listes denses
class CompactAudioCard extends StatelessWidget {
  final Song song;
  final VoidCallback? onTap;
  final VoidCallback? onPlay;
  final VoidCallback? onFavorite;
  final bool isPlaying;
  final bool isFavorite;
  final int index;

  const CompactAudioCard({
    super.key,
    required this.song,
    this.onTap,
    this.onPlay,
    this.onFavorite,
    this.isPlaying = false,
    this.isFavorite = false,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            // Index or playing indicator
            SizedBox(
              width: 24,
              child: isPlaying
                  ? const Icon(
                      Icons.equalizer,
                      color: Color(0xFF6C5CE7),
                      size: 16,
                    )
                  : Text(
                      '$index',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
            ),

            const SizedBox(width: 16),

            // Album art (small)
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: AppUtils.getGenreColor(
                  song.genre,
                ).withValues(alpha: 0.3),
              ),
              child: Icon(
                AppUtils.getGenreIcon(song.genre),
                color: AppUtils.getGenreColor(song.genre),
                size: 20,
              ),
            ),

            const SizedBox(width: 12),

            // Song info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    style: TextStyle(
                      color: isPlaying ? const Color(0xFF6C5CE7) : Colors.white,
                      fontSize: 14,
                      fontWeight: isPlaying
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${song.artist} • ${AppUtils.formatDuration(song.duration)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Favorite button
            if (onFavorite != null)
              IconButton(
                onPressed: onFavorite,
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? Colors.red : Colors.white70,
                  size: 20,
                ),
                splashRadius: 20,
              ),
            // Play button
            if (onPlay != null)
              IconButton(
                onPressed: onPlay,
                icon: Icon(
                  isPlaying ? Icons.pause : Icons.play_arrow,
                  color: isPlaying ? const Color(0xFF6C5CE7) : Colors.white70,
                  size: 24,
                ),
                splashRadius: 20,
              ),
          ],
        ),
      ),
    );
  }
}

/// Version grille de la carte audio
class GridAudioCard extends StatelessWidget {
  final Song song;
  final VoidCallback? onTap;
  final VoidCallback? onPlay;
  final VoidCallback? onFavorite;
  final bool isPlaying;
  final bool isFavorite;

  const GridAudioCard({
    super.key,
    required this.song,
    this.onTap,
    this.onPlay,
    this.onFavorite,
    this.isPlaying = false,
    this.isFavorite = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: isPlaying ? 8 : 4,
      color: isPlaying ? const Color(0xFF3D3D5C) : const Color(0xFF2D2D44),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isPlaying
            ? const BorderSide(color: Color(0xFF6C5CE7), width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Album art
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  color: AppUtils.getGenreColor(
                    song.genre,
                  ).withValues(alpha: 0.3),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(
                        AppUtils.getGenreIcon(song.genre),
                        color: AppUtils.getGenreColor(song.genre),
                        size: 48,
                      ),
                    ),

                    if (isPlaying)
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(12),
                            ),
                            color: Colors.black.withValues(alpha: 0.5),
                          ),
                          child: const Icon(
                            Icons.play_arrow,
                            color: Colors.white,
                            size: 48,
                          ),
                        ),
                      ),

                    if (onPlay != null)
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF6C5CE7),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: IconButton(
                            onPressed: onPlay,
                            icon: Icon(
                              isPlaying ? Icons.pause : Icons.play_arrow,
                              color: Colors.white,
                              size: 20,
                            ),
                            splashRadius: 20,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Song info
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      song.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      song.artist,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

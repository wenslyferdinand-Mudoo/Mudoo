import 'package:flutter/material.dart';
import '../models/audio_model.dart';
import '../models/track_entity.dart';
import '../services/unified_audio_service.dart';
import '../core/utils.dart';

// cspell:disable

/// Mini-lecteur flottant persistant
/// Affiché en bas de l'écran lorsqu'une chanson est en lecture
class MiniPlayer extends StatefulWidget {
  final VoidCallback? onExpand;
  final VoidCallback? onClose;
  final bool showCloseButton;

  const MiniPlayer({
    super.key,
    this.onExpand,
    this.onClose,
    this.showCloseButton = false,
  });

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> with TickerProviderStateMixin {
  late AnimationController _slideController;
  late AnimationController _progressController;
  late Animation<Offset> _slideAnimation;

  Song? _currentSong;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();

    // Animation de slide
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0.0, 1.0), end: Offset.zero).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
        );

    // Animation de progression
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _setupListeners();
  }

  void _setupListeners() {
    final service = UnifiedAudioService.instance;

    service.currentTrack.addListener(_onTrackChanged);
    service.isPlaying.addListener(_onPlaybackStateChanged);
    service.position.addListener(_onPositionChanged);
    service.duration.addListener(_onDurationChanged);

    _syncAllState();
  }

  void _onTrackChanged() {
    if (!mounted) return;
    final service = UnifiedAudioService.instance;
    final track = service.currentTrack.value;

    setState(() {
      _currentSong = track != null
          ? Song(
              id: track.id,
              title: track.title,
              artist: track.artist,
              album: track.album,
              albumArt: track.coverUrl ?? '',
              duration: track.duration.inMilliseconds,
              filePath: track.path,
              genre: track.genre ?? 'Unknown',
              year: track.year ?? 0,
              addedDate: DateTime.now(),
              lastPlayed: DateTime.now(),
            )
          : null;

      if (_currentSong != null) {
        _slideController.forward();
      } else {
        _slideController.reverse();
      }
    });
  }

  void _onPlaybackStateChanged() {
    if (!mounted) return;
    setState(() {
      _isPlaying = UnifiedAudioService.instance.isPlaying.value;
    });
  }

  void _onPositionChanged() {
    if (!mounted) return;
    setState(() {
      _position = UnifiedAudioService.instance.position.value;
    });
  }

  void _onDurationChanged() {
    if (!mounted) return;
    setState(() {
      _duration = UnifiedAudioService.instance.duration.value;
    });
  }

  void _syncAllState() {
    final service = UnifiedAudioService.instance;
    final track = service.currentTrack.value;

    _currentSong = track != null
        ? Song(
            id: track.id,
            title: track.title,
            artist: track.artist,
            album: track.album,
            albumArt: track.coverUrl ?? '',
            duration: track.duration.inMilliseconds,
            filePath: track.path,
            genre: track.genre ?? 'Unknown',
            year: track.year ?? 0,
            addedDate: DateTime.now(),
            lastPlayed: DateTime.now(),
          )
        : null;
    _isPlaying = service.isPlaying.value;
    _position = service.position.value;
    _duration = service.duration.value;

    if (_currentSong != null) {
      _slideController.forward();
    }
  }

  @override
  void dispose() {
    final service = UnifiedAudioService.instance;
    service.currentTrack.removeListener(_onTrackChanged);
    service.isPlaying.removeListener(_onPlaybackStateChanged);
    service.position.removeListener(_onPositionChanged);
    service.duration.removeListener(_onDurationChanged);

    _slideController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Ne pas afficher si aucune chanson n'est en lecture
    if (_currentSong == null) {
      return const SizedBox.shrink();
    }

    return SlideTransition(
      position: _slideAnimation,
      child: Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF2D2D44),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: const Color(0xFF6C5CE7).withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onExpand,
            borderRadius: BorderRadius.circular(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Progress bar
                _buildProgressBar(),

                // Main content
                Container(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      // Album art
                      _buildAlbumArt(_currentSong!),

                      const SizedBox(width: 12),

                      // Song info
                      Expanded(child: _buildSongInfo(_currentSong!)),

                      // Controls
                      _buildControls(),

                      // Close button
                      if (widget.showCloseButton) ...[
                        const SizedBox(width: 8),
                        _buildCloseButton(),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Construire la barre de progression
  Widget _buildProgressBar() {
    final durMs = _duration.inMilliseconds;
    final posMs = _position.inMilliseconds;
    final progress = durMs > 0 ? (posMs / durMs).clamp(0.0, 1.0) : 0.0;

    return Container(
      height: 3,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: LinearProgressIndicator(
        value: progress,
        backgroundColor: Colors.white.withValues(alpha: 0.1),
        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF6C5CE7)),
        minHeight: 3,
      ),
    );
  }

  /// Construire l'image de l'album
  Widget _buildAlbumArt(Song song) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: AppUtils.getGenreColor(song.genre).withValues(alpha: 0.3),
      ),
      child: Stack(
        children: [
          // Genre icon
          Center(
            child: Icon(
              AppUtils.getGenreIcon(song.genre),
              color: AppUtils.getGenreColor(song.genre),
              size: 24,
            ),
          ),

          // Playing indicator animation
          if (_isPlaying)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.black.withValues(alpha: 0.3),
                ),
                child: const Center(
                  child: Icon(
                    Icons.equalizer,
                    color: Color(0xFF6C5CE7),
                    size: 20,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Construire les informations de la chanson
  Widget _buildSongInfo(Song song) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Title
        Text(
          song.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),

        const SizedBox(height: 2),

        // Artist and progress
        Row(
          children: [
            // Artist
            Expanded(
              child: Text(
                song.artist,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            // Time
            Text(
              '${AppUtils.formatDuration(_position.inMilliseconds)} / '
              '${AppUtils.formatDuration(_duration.inMilliseconds)}',
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ],
        ),
      ],
    );
  }

  /// Construire les contrôles
  Widget _buildControls() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Previous
        IconButton(
          onPressed: () => UnifiedAudioService.instance.previous(),
          icon: const Icon(
            Icons.skip_previous,
            color: Colors.white70,
            size: 24,
          ),
          splashRadius: 20,
        ),

        // Play/Pause
        GestureDetector(
          onTap: () {
            final service = UnifiedAudioService.instance;
            if (_isPlaying) {
              service.pause();
            } else {
              service.play();
            }
          },
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF6C5CE7),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C5CE7).withValues(alpha: 0.3),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Icon(
              _isPlaying ? Icons.pause : Icons.play_arrow,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),

        // Next
        IconButton(
          onPressed: () => UnifiedAudioService.instance.next(),
          icon: const Icon(Icons.skip_next, color: Colors.white70, size: 24),
          splashRadius: 20,
        ),
      ],
    );
  }

  /// Construire le bouton de fermeture
  Widget _buildCloseButton() {
    return IconButton(
      onPressed: widget.onClose,
      icon: const Icon(Icons.close, color: Colors.white70, size: 20),
      splashRadius: 16,
    );
  }
}

/// Version simplifiée du mini-lecteur pour les espaces restreints
class CompactMiniPlayer extends StatelessWidget {
  final VoidCallback? onExpand;
  final VoidCallback? onClose;

  const CompactMiniPlayer({super.key, this.onExpand, this.onClose});

  @override
  Widget build(BuildContext context) {
    final service = UnifiedAudioService.instance;

    return ValueListenableBuilder<TrackEntity?>(
      valueListenable: service.currentTrack,
      builder: (context, currentTrack, _) {
        if (currentTrack == null) {
          return const SizedBox.shrink();
        }

        return ValueListenableBuilder<bool>(
          valueListenable: service.isPlaying,
          builder: (context, isPlaying, _) {
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF2D2D44),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onExpand,
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    children: [
                      // Album art (small)
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          color: AppUtils.getGenreColor(
                            currentTrack.genre ?? 'Pop',
                          ).withValues(alpha: 0.3),
                        ),
                        child: Icon(
                          AppUtils.getGenreIcon(currentTrack.genre ?? 'Pop'),
                          color: AppUtils.getGenreColor(
                            currentTrack.genre ?? 'Pop',
                          ),
                          size: 16,
                        ),
                      ),

                      const SizedBox(width: 8),

                      // Song info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              currentTrack.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              currentTrack.artist,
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

                      // Play/Pause button
                      Container(
                        decoration: const BoxDecoration(
                          color: Color(0xFF6C5CE7),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          onPressed: () {
                            if (isPlaying) {
                              service.pause();
                            } else {
                              service.play();
                            }
                          },
                          icon: Icon(
                            isPlaying ? Icons.pause : Icons.play_arrow,
                            color: Colors.white,
                            size: 16,
                          ),
                          splashRadius: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Widget pour afficher le mini-lecteur en position fixe en bas
class FloatingMiniPlayer extends StatelessWidget {
  final Widget child;
  final VoidCallback? onExpand;
  final VoidCallback? onClose;
  final bool showCloseButton;

  const FloatingMiniPlayer({
    super.key,
    required this.child,
    this.onExpand,
    this.onClose,
    this.showCloseButton = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Main content
        child,

        // Mini player at bottom
        Positioned(
          bottom: MediaQuery.of(context).padding.bottom + 16,
          left: 16,
          right: 16,
          child: MiniPlayer(
            onExpand: onExpand,
            onClose: onClose,
            showCloseButton: showCloseButton,
          ),
        ),
      ],
    );
  }
}

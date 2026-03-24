import 'package:flutter/material.dart';
import '../models/audio_model.dart';
import '../services/audio_service.dart';
import '../core/utils.dart';

/// MiniPlayer flottant persistant
/// Toujours visible en bas de l'écran avec navigation vers PlayerScreen
class MiniPlayer extends StatefulWidget {
  const MiniPlayer({Key? key}) : super(key: key);

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer>
    with SingleTickerProviderStateMixin {
  late AudioService _audioService;
  late AnimationController _slideController;
  late AnimationController _progressController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _progressAnimation;
  late Animation<double> _fadeAnimation;
  
  Song? _currentSong;
  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  bool _isVisible = false;

  @override
  void initState() {
    super.initState();
    _audioService = AudioService();
    
    // Animation controllers
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    
    // Animations
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeInCubic,
    ));
    
    _progressAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_progressController);
    
    _initializePlayer();
  }

  @override
  void dispose() {
    _slideController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  void _initializePlayer() {
    // Écouter les changements d'état du lecteur
    _audioService.stateStream.listen((playerState) {
      if (mounted) {
        setState(() {
          final newSong = playerState.currentSong;
          final wasPlaying = _isPlaying;
          
          _currentSong = newSong;
          _isPlaying = playerState.playbackState == PlaybackState.playing;
          _currentPosition = Duration(milliseconds: playerState.currentPosition);
          _totalDuration = Duration(milliseconds: playerState.duration);
          
          // Animation de changement de chanson
          if (newSong != null && newSong.id != _currentSong?.id) {
            _animateSongChange();
          }
          
          // Animation de play/pause
          if (wasPlaying != _isPlaying) {
            _animatePlayPause();
          }
          
          // Gérer la visibilité
          _updateVisibility();
        });
      }
    });
  }

  void _updateVisibility() {
    final shouldBeVisible = _currentSong != null;
    if (shouldBeVisible != _isVisible) {
      _isVisible = shouldBeVisible;
      if (_isVisible) {
        _slideController.forward();
      } else {
        _slideController.reverse();
      }
    }
  }

  void _animateSongChange() {
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeInCubic,
    ));
    _slideController.forward();
  }

  void _animatePlayPause() {
    _progressAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_progressController);
    _progressController.forward();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isVisible) {
      return const SizedBox.shrink();
    }

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: GestureDetector(
            onTap: _openPlayerScreen,
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF2D2D44),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 20,
                    spreadRadius: 5,
                    offset: const Offset(0, 5),
                  ),
                  BoxShadow(
                    color: AppUtils.getGenreColor(_currentSong?.genre ?? 'Pop')
                        .withValues(alpha: 0.2),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ],
                border: Border.all(
                  color: const Color(0xFF6C5CE7).withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Barre de progression
                  _buildProgressBar(),
                  
                  // Contenu principal
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        // Cover art
                        _buildCoverArt(),
                        
                        const SizedBox(width: 12),
                        
                        // Informations
                        Expanded(
                          child: _buildSongInfo(),
                        ),
                        
                        const SizedBox(width: 12),
                        
                        // Boutons de contrôle
                        _buildControls(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Construire la barre de progression
  Widget _buildProgressBar() {
    if (_totalDuration.inMilliseconds == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 3,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: AnimatedBuilder(
        animation: _progressAnimation,
        builder: (context, child) {
          return LinearProgressIndicator(
            value: _currentPosition.inMilliseconds / _totalDuration.inMilliseconds,
            backgroundColor: Colors.white.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation<Color>(
              const Color(0xFF6C5CE7),
            ),
            minHeight: 3,
          );
        },
      ),
    );
  }

  /// Construire le cover art
  Widget _buildCoverArt() {
    return AnimatedBuilder(
      animation: _progressAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _isPlaying ? 1.0 + (_progressAnimation.value * 0.1) : 1.0,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppUtils.getGenreColor(_currentSong?.genre ?? 'Pop'),
                  AppUtils.getGenreColor(_currentSong?.genre ?? 'Pop')
                      .withValues(alpha: 0.7),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Icône du genre
                Center(
                  child: Icon(
                    AppUtils.getGenreIcon(_currentSong?.genre ?? 'Pop'),
                    color: Colors.white.withValues(alpha: 0.8),
                    size: 20,
                  ),
                ),
                // Indicateur de lecture
                if (_isPlaying)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.black.withValues(alpha: 0.2),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.equalizer,
                          color: Color(0xFF6C5CE7),
                          size: 16,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Construire les informations de la chanson
  Widget _buildSongInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Titre avec animation si changement
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (Widget child, Animation<double> animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(-0.2, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: Text(
            _currentSong?.title ?? '',
            key: ValueKey(_currentSong?.id ?? 'empty'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        
        const SizedBox(height: 2),
        
        // Artiste avec animation si changement
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (Widget child, Animation<double> animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(-0.2, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: Text(
            _currentSong?.artist ?? '',
            key: ValueKey('${_currentSong?.id ?? 'empty'}_artist'),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        
        // Temps restant
        if (_totalDuration.inMilliseconds > 0)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '${AppUtils.formatDuration(_currentPosition.inMilliseconds)} / ${AppUtils.formatDuration(_totalDuration.inMilliseconds)}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 10,
              ),
            ),
          ),
      ],
    );
  }

  /// Construire les boutons de contrôle
  Widget _buildControls() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Bouton précédent
        AnimatedBuilder(
          animation: _progressAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: 0.8 + (_progressAnimation.value * 0.2),
              child: IconButton(
                onPressed: _previousTrack,
                icon: const Icon(
                  Icons.skip_previous,
                  color: Colors.white70,
                  size: 24,
                ),
                splashRadius: 20,
              ),
            );
          },
        ),
        
        const SizedBox(width: 4),
        
        // Bouton play/pause principal
        AnimatedBuilder(
          animation: _progressAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: 1.0 + (_progressAnimation.value * 0.2),
              child: GestureDetector(
                onTap: _togglePlayPause,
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
            );
          },
        ),
        
        const SizedBox(width: 4),
        
        // Bouton suivant
        AnimatedBuilder(
          animation: _progressAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: 0.8 + (_progressAnimation.value * 0.2),
              child: IconButton(
                onPressed: _nextTrack,
                icon: const Icon(
                  Icons.skip_next,
                  color: Colors.white70,
                  size: 24,
                ),
                splashRadius: 20,
              ),
            );
          },
        ),
      ],
    );
  }

  /// Actions utilisateur
  void _openPlayerScreen() {
    // Navigation vers PlayerScreen avec animation
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) {
          // Importer PlayerScreen ici ou passer par une route nommée
          return Container(); // Placeholder - à remplacer par PlayerScreen
        },
        transitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _togglePlayPause() {
    if (_isPlaying) {
      _audioService.pause();
    } else {
      _audioService.resume();
    }
  }

  void _previousTrack() {
    _audioService.previous();
  }

  void _nextTrack() {
    _audioService.next();
  }
}

/// Version compacte du MiniPlayer pour les écrans avec peu d'espace
class CompactMiniPlayer extends StatelessWidget {
  const CompactMiniPlayer({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PlayerState>(
      stream: AudioService().stateStream,
      builder: (context, snapshot) {
        final playerState = snapshot.data;
        final currentSong = playerState?.currentSong;
        
        if (currentSong == null) {
          return const SizedBox.shrink();
        }

        return Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: GestureDetector(
            onTap: () {
              // Navigation vers PlayerScreen
              Navigator.pushNamed(context, '/player');
            },
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF2D2D44),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 15,
                    spreadRadius: 3,
                    offset: const Offset(0, 3),
                  ),
                ],
                border: Border.all(
                  color: const Color(0xFF6C5CE7).withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  // Cover art miniature
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppUtils.getGenreColor(currentSong.genre),
                          AppUtils.getGenreColor(currentSong.genre)
                              .withValues(alpha: 0.7),
                        ],
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        AppUtils.getGenreIcon(currentSong.genre),
                        color: Colors.white.withValues(alpha: 0.8),
                        size: 14,
                      ),
                    ),
                  ),
                  
                  const SizedBox(width: 12),
                  
                  // Informations
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          currentSong.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          currentSong.artist,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 10,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  
                  // Bouton play/pause
                  GestureDetector(
                    onTap: () {
                      if (playerState?.playbackState == PlaybackState.playing) {
                        AudioService().pause();
                      } else {
                        AudioService().resume();
                      }
                    },
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C5CE7),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        playerState?.playbackState == PlaybackState.playing
                            ? Icons.pause
                            : Icons.play_arrow,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Widget wrapper pour intégrer le MiniPlayer dans n'importe quel écran
class MiniPlayerWrapper extends StatelessWidget {
  final Widget child;
  final bool useCompactVersion;

  const MiniPlayerWrapper({
    Key? key,
    required this.child,
    this.useCompactVersion = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Contenu principal de l'écran
          child,
          
          // MiniPlayer en bas
          if (useCompactVersion)
            const CompactMiniPlayer()
          else
            const MiniPlayer(),
          
          // Padding pour éviter que le contenu ne soit caché par le MiniPlayer
          if (!useCompactVersion)
            const Padding(
              padding: EdgeInsets.only(bottom: 100), // Hauteur du MiniPlayer + marge
              child: SizedBox.shrink(),
            ),
        ],
      ),
    );
  }
}

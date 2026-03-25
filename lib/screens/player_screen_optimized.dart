import 'package:flutter/material.dart';
import '../models/audio_model.dart';
import '../services/audio_service.dart';
import '../core/utils.dart';
import '../core/logger.dart';

/// Écran du lecteur audio complet
/// Affiche la chanson en cours avec contrôles avancés et animations fluides
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({Key? key}) : super(key: key);

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with TickerProviderStateMixin {
  late AudioService _audioService;
  late AnimationController _albumArtController;
  late AnimationController _progressController;
  late AnimationController _controlsController;
  late Animation<double> _albumArtRotation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  
  bool _isLyricsVisible = false;
  bool _isQueueVisible = false;

  @override
  void initState() {
    super.initState();
    _audioService = AudioService();
    
    // Animation controller pour l'album art (rotation quand joue)
    _albumArtController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    );
    _albumArtRotation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_albumArtController);
    
    // Animation controller pour la barre de progression
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    // Animation controller pour les contrôles
    _controlsController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    
    // Animations de transition
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controlsController,
      curve: Curves.easeOutCubic,
    ));
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controlsController,
      curve: Curves.easeInCubic,
    ));
    
    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controlsController,
      curve: Curves.elasticOut,
    ));
    
    _startAnimations();
  }

  @override
  void dispose() {
    _albumArtController.dispose();
    _progressController.dispose();
    _controlsController.dispose();
    super.dispose();
  }

  void _startAnimations() {
    _controlsController.forward();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C1C2E),
      body: StreamBuilder<PlayerState>(
        stream: _audioService.stateStream,
        builder: (context, snapshot) {
          final playerState = snapshot.data;
          
          if (playerState?.currentSong == null) {
            return _buildEmptyState();
          }

          // Gérer l'animation de rotation de l'album art
          if (playerState!.playbackState == PlaybackState.playing) {
            _albumArtController.repeat();
          } else {
            _albumArtController.stop();
          }

          return SlideTransition(
            position: _slideAnimation,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: _buildPlayerContent(playerState),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Construire l'état vide (aucune chanson)
  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.music_note,
            color: Colors.white24,
            size: 80,
          ),
          SizedBox(height: 16),
          Text(
            'Aucune chanson en lecture',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Sélectionnez une chanson pour commencer',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  /// Construire le contenu principal du lecteur
  Widget _buildPlayerContent(PlayerState playerState) {
    final song = playerState.currentSong!;
    
    return Column(
      children: [
        // Header avec bouton retour
        _buildHeader(),
        
        // Album art animé
        Expanded(
          flex: 3,
          child: _buildAlbumArt(song),
        ),
        
        const SizedBox(height: 32),
        
        // Informations sur la chanson
        _buildSongInfo(song),
        
        const SizedBox(height: 24),
        
        // Barre de progression
        _buildProgressBar(playerState),
        
        const SizedBox(height: 32),
        
        // Contrôles de lecture
        _buildPlaybackControls(playerState),
        
        const SizedBox(height: 24),
        
        // Options supplémentaires
        _buildAdditionalControls(playerState),
        
        const SizedBox(height: 32),
      ],
    );
  }

  /// Construire l'en-tête
  Widget _buildHeader() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Bouton retour
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(
                Icons.keyboard_arrow_down,
                color: Colors.white,
                size: 32,
              ),
            ),
            
            // Texte "EN LECTURE"
            const Text(
              'EN LECTURE',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 2,
              ),
            ),
            
            // Menu options
            IconButton(
              onPressed: _showMoreOptions,
              icon: const Icon(
                Icons.more_vert,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Construire l'album art avec animation de rotation
  Widget _buildAlbumArt(Song song) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 32),
      child: AnimatedBuilder(
        animation: _albumArtRotation,
        builder: (context, child) {
          return Transform.rotate(
            angle: _albumArtRotation.value * 2 * 3.14159,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppUtils.getGenreColor(song.genre).withValues(alpha: 0.4),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppUtils.getGenreColor(song.genre),
                        AppUtils.getGenreColor(song.genre).withValues(alpha: 0.7),
                      ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Icône du genre au centre
                      Center(
                        child: Icon(
                          AppUtils.getGenreIcon(song.genre),
                          color: Colors.white.withValues(alpha: 0.8),
                          size: 80,
                        ),
                      ),
                      
                      // Overlay effet de profondeur
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: RadialGradient(
                              center: Alignment.center,
                              radius: 0.8,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.2),
                              ],
                            ),
                          ),
                        ),
                      ),
                      
                      // Indicateur de lecture
                      if (_audioService.currentState.playbackState == PlaybackState.playing)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              color: Colors.black.withValues(alpha: 0.1),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.equalizer,
                                color: Color(0xFF6C5CE7),
                                size: 30,
                              ),
                            ),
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

  /// Construire les informations sur la chanson
  Widget _buildSongInfo(Song song) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          // Titre
          Text(
            song.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          
          const SizedBox(height: 8),
          
          // Artiste et album
          Text(
            song.artist,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 4),
          
          Text(
            song.album,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Construire la barre de progression
  Widget _buildProgressBar(PlayerState playerState) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          // Slider de progression
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 8,
              ),
              trackHeight: 4,
              thumbColor: const Color(0xFF6C5CE7),
              activeTrackColor: const Color(0xFF6C5CE7),
              inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
              overlayColor: const Color(0xFF6C5CE7).withValues(alpha: 0.2),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            ),
            child: Slider(
              value: playerState.duration > 0
                  ? playerState.currentPosition / playerState.duration
                  : 0.0,
              onChanged: (value) {
                final newPosition = (value * playerState.duration).toInt();
                _audioService.seekTo(newPosition);
              },
            ),
          ),
          
          const SizedBox(height: 8),
          
          // Temps
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppUtils.formatDuration(playerState.currentPosition),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              Text(
                AppUtils.formatDuration(playerState.duration),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Construire les contrôles de lecture principaux
  Widget _buildPlaybackControls(PlayerState playerState) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Shuffle
          IconButton(
            onPressed: () => _toggleShuffle(),
            icon: Icon(
              Icons.shuffle,
              color: playerState.playbackMode == PlaybackMode.shuffle
                  ? const Color(0xFF6C5CE7)
                  : Colors.white70,
              size: 24,
            ),
          ),
          
          // Previous
          IconButton(
            onPressed: () => _audioService.previous(),
            icon: const Icon(
              Icons.skip_previous,
              color: Colors.white,
              size: 32,
            ),
          ),
          
          // Play/Pause
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF6C5CE7),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C5CE7).withValues(alpha: 0.3),
                  blurRadius: 15,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: IconButton(
              onPressed: () {
                if (playerState.playbackState == PlaybackState.playing) {
                  _audioService.pause();
                } else {
                  _audioService.resume();
                }
              },
              icon: Icon(
                playerState.playbackState == PlaybackState.playing
                    ? Icons.pause
                    : Icons.play_arrow,
                color: Colors.white,
                size: 40,
              ),
              splashRadius: 30,
            ),
          ),
          
          // Next
          IconButton(
            onPressed: () => _audioService.next(),
            icon: const Icon(
              Icons.skip_next,
              color: Colors.white,
              size: 32,
            ),
          ),
          
          // Repeat
          IconButton(
            onPressed: () => _toggleRepeat(),
            icon: _buildRepeatIcon(playerState.playbackMode),
          ),
        ],
      ),
    );
  }

  /// Construire l'icône de répétition
  Widget _buildRepeatIcon(PlaybackMode mode) {
    IconData icon;
    Color color;
    
    switch (mode) {
      case PlaybackMode.repeatOne:
        icon = Icons.repeat_one;
        color = const Color(0xFF6C5CE7);
        break;
      case PlaybackMode.repeatAll:
        icon = Icons.repeat;
        color = const Color(0xFF6C5CE7);
        break;
      default:
        icon = Icons.repeat;
        color = Colors.white70;
    }
    
    return Icon(icon, color: color, size: 24);
  }

  /// Construire les contrôles supplémentaires
  Widget _buildAdditionalControls(PlayerState playerState) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Like/Favorite
          IconButton(
            onPressed: () => _toggleLike(),
            icon: Icon(
              playerState.isLiked ? Icons.favorite : Icons.favorite_border,
              color: playerState.isLiked ? Colors.red : Colors.white70,
              size: 24,
            ),
          ),
          
          // Lyrics
          IconButton(
            onPressed: () => _toggleLyrics(),
            icon: Icon(
              Icons.lyrics,
              color: _isLyricsVisible ? const Color(0xFF6C5CE7) : Colors.white70,
              size: 24,
            ),
          ),
          
          // Queue
          IconButton(
            onPressed: () => _toggleQueue(),
            icon: Icon(
              Icons.queue_music,
              color: _isQueueVisible ? const Color(0xFF6C5CE7) : Colors.white70,
              size: 24,
            ),
          ),
          
          // Share
          IconButton(
            onPressed: _shareSong,
            icon: const Icon(
              Icons.share,
              color: Colors.white70,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  /// Actions utilisateur
  void _toggleShuffle() {
    PlaybackMode newMode;
    switch (_audioService.currentState.playbackMode) {
      case PlaybackMode.shuffle:
        newMode = PlaybackMode.normal;
        break;
      default:
        newMode = PlaybackMode.shuffle;
    }
    _audioService.setPlaybackMode(newMode);
  }

  void _toggleRepeat() {
    PlaybackMode newMode;
    switch (_audioService.currentState.playbackMode) {
      case PlaybackMode.normal:
        newMode = PlaybackMode.repeatAll;
        break;
      case PlaybackMode.repeatAll:
        newMode = PlaybackMode.repeatOne;
        break;
      case PlaybackMode.repeatOne:
        newMode = PlaybackMode.normal;
        break;
      default:
        newMode = PlaybackMode.normal;
    }
    _audioService.setPlaybackMode(newMode);
  }

  void _toggleLike() {
    // Implémenter la logique de like
    Logger.info('Toggle like', 'lib\screens\player_screen_optimized');
  }

  void _toggleLyrics() {
    setState(() {
      _isLyricsVisible = !_isLyricsVisible;
      _isQueueVisible = false;
    });
  }

  void _toggleQueue() {
    setState(() {
      _isQueueVisible = !_isQueueVisible;
      _isLyricsVisible = false;
    });
  }

  void _shareSong() {
    // Implémenter le partage
    Logger.info('Share song', 'lib\screens\player_screen_optimized');
  }

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF2D2D44),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildOptionsSheet(),
    );
  }

  /// Construire la feuille d'options
  Widget _buildOptionsSheet() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          
          // Options
          ListTile(
            leading: const Icon(Icons.add_to_queue, color: Color(0xFF6C5CE7)),
            title: const Text('Ajouter à la file d'attente'),
            onTap: () {
              Navigator.pop(context);
              // Ajouter à la file d'attente
            },
          ),
          ListTile(
            leading: const Icon(Icons.playlist_add, color: Color(0xFF6C5CE7)),
            title: const Text('Ajouter à une playlist'),
            onTap: () {
              Navigator.pop(context);
              // Ajouter à une playlist
            },
          ),
          ListTile(
            leading: const Icon(Icons.download, color: Color(0xFF6C5CE7)),
            title: const Text('Télécharger'),
            onTap: () {
              Navigator.pop(context);
              // Télécharger
            },
          ),
          ListTile(
            leading: const Icon(Icons.info, color: Color(0xFF6C5CE7)),
            title: const Text('Informations sur la chanson'),
            onTap: () {
              Navigator.pop(context);
              // Afficher les informations
            },
          ),
        ],
      ),
    );
  }
}

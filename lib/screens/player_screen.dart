import 'package:flutter/material.dart';
import '../models/audio_model.dart';
import '../services/audio_service.dart';
import '../services/recommendation_service.dart';
import '../widgets/audio_card.dart';
import '../core/utils.dart';

/// Écran du lecteur audio complet
/// Affiche la chanson en cours avec contrôles avancés
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with TickerProviderStateMixin {
  late AudioService _audioService;
  late RecommendationService _recommendationService;
  late AnimationController _albumArtController;
  late AnimationController _progressController;
  late Animation<double> _albumArtRotation;
  
  List<Song> _upNextSongs = [];
  bool _isLyricsVisible = false;
  bool _isQueueVisible = false;

  @override
  void initState() {
    super.initState();
    _audioService = AudioService();
    _recommendationService = RecommendationService();
    
    // Animation de rotation de l'album art
    _albumArtController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    );
    _albumArtRotation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_albumArtController);
    
    // Animation de progression
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    
    _loadUpNextSongs();
  }

  @override
  void dispose() {
    _albumArtController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  void _loadUpNextSongs() async {
    if (_audioService.currentSong != null) {
      final similarSongs = await _recommendationService.getSimilarSongs(_audioService.currentSong!);
      setState(() {
        _upNextSongs = similarSongs.take(5).toList();
      });
    }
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
            return const Center(
              child: Text(
                'Aucune chanson en lecture',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          // Gérer l'animation de rotation
          if (playerState!.playbackState == PlaybackState.playing) {
            _albumArtController.repeat();
          } else {
            _albumArtController.stop();
          }

          return Column(
            children: [
              // Top bar
              _buildTopBar(),
              
              // Main content
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // Album art
                      _buildAlbumArt(playerState.currentSong!),
                      
                      // Song info
                      _buildSongInfo(playerState.currentSong!),
                      
                      // Progress bar
                      _buildProgressBar(playerState),
                      
                      // Controls
                      _buildControls(playerState),
                      
                      // Bottom sections
                      if (_isLyricsVisible)
                        _buildLyrics(playerState.currentSong!)
                      else if (_isQueueVisible)
                        _buildQueue()
                      else
                        _buildUpNext(),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Construire la barre supérieure
  Widget _buildTopBar() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Minimize button
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(
                Icons.keyboard_arrow_down,
                color: Colors.white,
                size: 32,
              ),
            ),
            
            // Now playing text
            const Text(
              'EN LECTURE',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 2,
              ),
            ),
            
            // More options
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

  /// Construire l'image de l'album avec animation
  Widget _buildAlbumArt(Song song) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      height: 320,
      child: AnimatedBuilder(
        animation: _albumArtRotation,
        builder: (context, child) {
          return Transform.rotate(
            angle: _albumArtRotation.value * 2 * 3.14159,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppUtils.getGenreColor(song.genre).withValues(alpha: 0.3),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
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
                      // Genre icon
                      Center(
                        child: Icon(
                          AppUtils.getGenreIcon(song.genre),
                          color: Colors.white.withValues(alpha: 0.8),
                          size: 80,
                        ),
                      ),
                      
                      // Overlay effect
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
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

  /// Construire les informations de la chanson
  Widget _buildSongInfo(Song song) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          // Title
          Text(
            song.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          
          const SizedBox(height: 8),
          
          // Artist
          Text(
            song.artist,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          
          const SizedBox(height: 4),
          
          // Album and year
          Text(
            '${song.album} • ${song.year > 0 ? song.year.toString() : ''}',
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
    return StreamBuilder<PlayerState>(
      stream: _audioService.stateStream,
      builder: (context, snapshot) {
        final state = snapshot.data ?? playerState;
        final progress = state.duration > 0
            ? state.currentPosition / state.duration
            : 0.0;
        
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            children: [
              // Progress bar
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 8,
                  ),
                  trackHeight: 4,
                ),
                child: Slider(
                  value: progress.clamp(0.0, 1.0),
                  onChanged: (value) {
                    final newPosition = (value * state.duration).toInt();
                    _audioService.seekTo(newPosition);
                  },
                  activeColor: const Color(0xFF6C5CE7),
                  inactiveColor: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              
              // Time labels
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppUtils.formatDuration(state.currentPosition),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    AppUtils.formatDuration(state.duration),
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
      },
    );
  }

  /// Construire les contrôles de lecture
  Widget _buildControls(PlayerState playerState) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Shuffle
          IconButton(
            onPressed: () {
              final mode = playerState.playbackMode == PlaybackMode.shuffle
                  ? PlaybackMode.normal
                  : PlaybackMode.shuffle;
              _audioService.setPlaybackMode(mode);
            },
            icon: Icon(
              Icons.shuffle,
              color: playerState.playbackMode == PlaybackMode.shuffle
                  ? const Color(0xFF6C5CE7)
                  : Colors.white70,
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
            onPressed: () {
              PlaybackMode mode;
              switch (playerState.playbackMode) {
                case PlaybackMode.normal:
                  mode = PlaybackMode.repeatAll;
                  break;
                case PlaybackMode.repeatAll:
                  mode = PlaybackMode.repeatOne;
                  break;
                case PlaybackMode.repeatOne:
                  mode = PlaybackMode.normal;
                  break;
                default:
                  mode = PlaybackMode.normal;
              }
              _audioService.setPlaybackMode(mode);
            },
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
    
    return Icon(icon, color: color);
  }

  /// Construire les actions du bas
  Widget _buildBottomActions() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Like
          StreamBuilder<PlayerState>(
            stream: _audioService.stateStream,
            builder: (context, snapshot) {
              final isLiked = snapshot.data?.isLiked ?? false;
              return IconButton(
                onPressed: () => _audioService.toggleLike(),
                icon: Icon(
                  isLiked ? Icons.favorite : Icons.favorite_border,
                  color: isLiked ? Colors.red : Colors.white70,
                ),
              );
            },
          ),
          
          // Lyrics
          IconButton(
            onPressed: () {
              setState(() {
                _isLyricsVisible = !_isLyricsVisible;
                _isQueueVisible = false;
              });
            },
            icon: Icon(
              Icons.lyrics,
              color: _isLyricsVisible ? const Color(0xFF6C5CE7) : Colors.white70,
            ),
          ),
          
          // Queue
          IconButton(
            onPressed: () {
              setState(() {
                _isQueueVisible = !_isQueueVisible;
                _isLyricsVisible = false;
              });
            },
            icon: Icon(
              Icons.queue_music,
              color: _isQueueVisible ? const Color(0xFF6C5CE7) : Colors.white70,
            ),
          ),
          
          // Share
          IconButton(
            onPressed: _shareSong,
            icon: const Icon(
              Icons.share,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  /// Construire les paroles
  Widget _buildLyrics(Song song) {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Paroles',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            song.lyrics ?? 'Paroles non disponibles',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 16,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  /// Construire la file d'attente
  Widget _buildQueue() {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'File d\'attente',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _audioService.queue.length,
            itemBuilder: (context, index) {
              final song = _audioService.queue[index];
              final isCurrent = index == _audioService.queueIndex;
              
              return ListTile(
                leading: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: isCurrent ? const Color(0xFF6C5CE7) : Colors.white70,
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                title: Text(
                  song.title,
                  style: TextStyle(
                    color: isCurrent ? const Color(0xFF6C5CE7) : Colors.white,
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                subtitle: Text(
                  song.artist,
                  style: const TextStyle(color: Colors.white70),
                ),
                trailing: isCurrent
                    ? const Icon(
                        Icons.equalizer,
                        color: Color(0xFF6C5CE7),
                        size: 16,
                      )
                    : null,
                onTap: () {
                  _audioService.playSong(song, 
                    queue: _audioService.queue, 
                    startIndex: index
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  /// Construire "À suivre"
  Widget _buildUpNext() {
    return Column(
      children: [
        _buildBottomActions(),
        Container(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'À suivre',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton(
                    onPressed: _loadUpNextSongs,
                    child: const Text(
                      'Actualiser',
                      style: TextStyle(color: Color(0xFF6C5CE7)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _upNextSongs.length,
                itemBuilder: (context, index) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: CompactAudioCard(
                      song: _upNextSongs[index],
                      onTap: () => _playNextSong(_upNextSongs[index]),
                      onPlay: () => _playNextSong(_upNextSongs[index]),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Jouer la chanson suivante
  void _playNextSong(Song song) {
    final currentQueue = List<Song>.from(_audioService.queue);
    final currentIndex = _audioService.queueIndex;
    
    // Ajouter la chanson à la position suivante
    if (currentIndex < currentQueue.length) {
      currentQueue.insert(currentIndex + 1, song);
    } else {
      currentQueue.add(song);
    }
    
    _audioService.addToQueue([song]);
  }

  /// Afficher plus d'options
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
            title: const Text('Ajouter à la file d\'attente'),
            onTap: () {
              Navigator.pop(context);
              // Add to queue logic
            },
          ),
          ListTile(
            leading: const Icon(Icons.playlist_add, color: Color(0xFF6C5CE7)),
            title: const Text('Ajouter à une playlist'),
            onTap: () {
              Navigator.pop(context);
              // Add to playlist logic
            },
          ),
          ListTile(
            leading: const Icon(Icons.download, color: Color(0xFF6C5CE7)),
            title: const Text('Télécharger'),
            onTap: () {
              Navigator.pop(context);
              // Download logic
            },
          ),
          ListTile(
            leading: const Icon(Icons.info, color: Color(0xFF6C5CE7)),
            title: const Text('Informations sur la chanson'),
            onTap: () {
              Navigator.pop(context);
              // Song info logic
            },
          ),
        ],
      ),
    );
  }

  /// Partager la chanson
  void _shareSong() {
    // Share logic
  }
}

import 'package:flutter/material.dart';
import '../models/audio_model.dart';
import '../services/audio_service_final.dart';
import '../services/recommendation_service_final.dart';
import '../widgets/mini_player.dart';
import '../widgets/audio_card.dart';
import '../core/logger.dart';

/// Écran principal de l'application Mudoo
/// Affiche les recommandations, playlists et navigation principale
class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  late AudioService _audioService;
  late RecommendationService _recommendationService;
  late TabController _tabController;
  late AnimationController _headerAnimationController;
  late AnimationController _sectionAnimationController;
  
  List<Song> _recommendedSongs = [];
  List<Playlist> _recentPlaylists = [];
  List<Song> _trendingSongs = [];
  bool _isLoading = true;
  String _selectedMood = 'energetic';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _audioService = AudioService();
    _recommendationService = RecommendationService();
    _tabController = TabController(length: 3, vsync: this);
    
    // Animation controllers
    _headerAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _sectionAnimationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _loadData();
    _startAnimations();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _headerAnimationController.dispose();
    _sectionAnimationController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      // Charger les données simulées
      await Future.delayed(const Duration(milliseconds: 1000));
      
      // Générer des chansons de démonstration
      _recommendedSongs = _generateSampleSongs();
      _recentPlaylists = _generateSamplePlaylists();
      _trendingSongs = _generateSampleSongs()..shuffle();
      
      // Initialiser le service de recommandation
      _recommendationService.initialize(_recommendedSongs);
      
      setState(() => _isLoading = false);
    } catch (e) {
      setState(() => _isLoading = false);
      Logger.info('Erreur lors du chargement des données: $e', 'lib\screens\home_screen_final');
    }
  }

  void _startAnimations() {
    _headerAnimationController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      _sectionAnimationController.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    return Scaffold(
      backgroundColor: const Color(0xFF1C1C2E),
      body: Column(
        children: [
          // Header avec animations
          _buildAnimatedHeader(),
          
          // Contenu principal
          Expanded(
            child: _isLoading 
                ? _buildLoadingState()
                : _buildContent(),
          ),
          
          // MiniPlayer en bas
          _buildMiniPlayerSection(),
        ],
      ),
    );
  }

  /// Construire le header animé
  Widget _buildAnimatedHeader() {
    return AnimatedBuilder(
      animation: _headerAnimationController,
      builder: (context, child) {
        final slideAnimation = Tween<Offset>(
          begin: const Offset(0, -1),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: _headerAnimationController,
          curve: Curves.easeOutCubic,
        ));

        final fadeAnimation = Tween<double>(
          begin: 0.0,
          end: 1.0,
        ).animate(_headerAnimationController);

        return SlideTransition(
          position: slideAnimation,
          child: FadeTransition(
            opacity: fadeAnimation,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                children: [
                  // Header principal
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bonjour, Utilisateur',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: fadeAnimation.value),
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Prêt à découvrir de la musique ?',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7 * fadeAnimation.value),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      // Bouton recherche
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        child: IconButton(
                          onPressed: _showSearch,
                          icon: Icon(
                            Icons.search,
                            color: Colors.white.withValues(alpha: 0.8),
                            size: 28,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFF2D2D44),
                            padding: const EdgeInsets.all(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Sélecteur d'humeur animé
                  _buildMoodSelector(fadeAnimation),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Construire le sélecteur d'humeur
  Widget _buildMoodSelector(Animation<double> fadeAnimation) {
    final moods = [
      {'name': 'energetic', 'icon': Icons.flash_on, 'color': Colors.orange},
      {'name': 'happy', 'icon': Icons.sentiment_very_satisfied, 'color': Colors.yellow},
      {'name': 'relaxed', 'icon': Icons.spa, 'color': Colors.green},
      {'name': 'focused', 'icon': Icons.psychology, 'color': Colors.blue},
      {'name': 'romantic', 'icon': Icons.favorite, 'color': Colors.pink},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Comment vous sentez-vous ?',
          style: TextStyle(
            color: Colors.white.withValues(alpha: fadeAnimation.value),
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 50,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: moods.length,
            itemBuilder: (context, index) {
              final mood = moods[index];
              final isSelected = _selectedMood == mood['name'];
              
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        mood['icon'] as IconData,
                        color: isSelected 
                            ? Colors.white 
                            : (mood['color'] as Color).withValues(alpha: 0.7),
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        mood['name'] as String,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  selected: isSelected,
                  onSelected: (selected) => _selectMood(mood['name'] as String),
                  backgroundColor: const Color(0xFF2D2D44),
                  selectedColor: mood['color'] as Color,
                  checkmarkColor: Colors.white,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Construire l'état de chargement
  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            color: Color(0xFF6C5CE7),
            strokeWidth: 3,
          ),
          SizedBox(height: 16),
          Text(
            'Chargement de votre musique...',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  /// Construire le contenu principal
  Widget _buildContent() {
    return AnimatedBuilder(
      animation: _sectionAnimationController,
      builder: (context, child) {
        final fadeAnimation = Tween<double>(
          begin: 0.0,
          end: 1.0,
        ).animate(CurvedAnimation(
          parent: _sectionAnimationController,
          curve: Curves.easeOutCubic,
        ));

        return FadeTransition(
          opacity: fadeAnimation,
          child: RefreshIndicator(
            onRefresh: _loadData,
            color: const Color(0xFF6C5CE7),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section recommandations
                  _buildRecommendationsSection(),
                  
                  const SizedBox(height: 24),
                  
                  // Section playlists récentes
                  _buildRecentPlaylistsSection(),
                  
                  const SizedBox(height: 24),
                  
                  // Section tendances
                  _buildTrendingSection(),
                  
                  const SizedBox(height: 24),
                  
                  // Section actions rapides
                  _buildQuickActionsSection(),
                  
                  // Padding pour le MiniPlayer
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Construire la section recommandations
  Widget _buildRecommendationsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recommandé pour vous',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: _showAllRecommendations,
              child: const Text(
                'Voir tout',
                style: TextStyle(
                  color: Color(0xFF6C5CE7),
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _recommendedSongs.length,
            itemBuilder: (context, index) {
              final song = _recommendedSongs[index];
              return AnimatedContainer(
                duration: Duration(milliseconds: 300 + (index * 50)),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.only(right: 12),
                child: GridAudioCard(
                  song: song,
                  onTap: () => _playSong(song),
                  onPlay: () => _playSong(song),
                  isPlaying: _audioService.currentSong?.id == song.id,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Construire la section playlists récentes
  Widget _buildRecentPlaylistsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Playlists récentes',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: _showAllPlaylists,
              child: const Text(
                'Voir tout',
                style: TextStyle(
                  color: Color(0xFF6C5CE7),
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: _recentPlaylists.take(4).length,
          itemBuilder: (context, index) {
            final playlist = _recentPlaylists[index];
            return AnimatedContainer(
              duration: Duration(milliseconds: 400 + (index * 100)),
              curve: Curves.easeOutCubic,
              child: _buildPlaylistCard(playlist),
            );
          },
        ),
      ],
    );
  }

  /// Construire la section tendances
  Widget _buildTrendingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Tendances actuelles',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            Icon(
              Icons.trending_up,
              color: const Color(0xFF6C5CE7),
              size: 24,
            ),
          ],
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _trendingSongs.take(5).length,
          itemBuilder: (context, index) {
            final song = _trendingSongs[index];
            return AnimatedContainer(
              duration: Duration(milliseconds: 300 + (index * 50)),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.only(bottom: 8),
              child: CompactAudioCard(
                song: song,
                index: index + 1,
                onTap: () => _playSong(song),
                onPlay: () => _playSong(song),
                isPlaying: _audioService.currentSong?.id == song.id,
              ),
            );
          },
        ),
      ],
    );
  }

  /// Construire la section actions rapides
  Widget _buildQuickActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Actions rapides',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildQuickAction(
                'Bibliothèque',
                Icons.library_music,
                () => _navigateToLibrary(),
                Colors.purple,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickAction(
                'Favoris',
                Icons.favorite,
                () => _showFavorites(),
                Colors.red,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickAction(
                'Téléchargements',
                Icons.download,
                () => _showDownloads(),
                Colors.green,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Construire une carte de playlist
  Widget _buildPlaylistCard(Playlist playlist) {
    return InkWell(
      onTap: () => _openPlaylist(playlist),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF2D2D44),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF6C5CE7).withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover image
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF6C5CE7).withValues(alpha: 0.8),
                      const Color(0xFFA29BFE).withValues(alpha: 0.6),
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(
                        Icons.playlist_play,
                        color: Colors.white.withValues(alpha: 0.8),
                        size: 32,
                      ),
                    ),
                    // Badge de nombre de chansons
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${playlist.totalSongs}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Playlist info
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      playlist.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      playlist.description,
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

  /// Construire une action rapide
  Widget _buildQuickAction(
    String title,
    IconData icon,
    VoidCallback onTap,
    Color color,
  ) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: color.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Construire la section MiniPlayer
  Widget _buildMiniPlayerSection() {
    return StreamBuilder<Song?>(
      stream: _audioService.currentSongStream,
      builder: (context, snapshot) {
        final currentSong = snapshot.data;
        
        if (currentSong == null) {
          return const SizedBox.shrink();
        }
        
        return const CompactMiniPlayer();
      },
    );
  }

  /// Actions utilisateur
  void _selectMood(String mood) {
    setState(() => _selectedMood = mood);
    _loadData();
  }

  void _playSong(Song song) {
    _audioService.playAudio(song);
  }

  void _showSearch() {
    // Navigation vers l'écran de recherche
    Logger.info('Navigation vers la recherche', 'lib\screens\home_screen_final');
  }

  void _showAllRecommendations() {
    // Navigation vers toutes les recommandations
    Logger.info('Afficher toutes les recommandations', 'lib\screens\home_screen_final');
  }

  void _showAllPlaylists() {
    // Navigation vers toutes les playlists
    Logger.info('Afficher toutes les playlists', 'lib\screens\home_screen_final');
  }

  void _navigateToLibrary() {
    Navigator.pushNamed(context, '/library');
  }

  void _showFavorites() {
    Logger.info('Afficher les favoris', 'lib\screens\home_screen_final');
  }

  void _showDownloads() {
    Logger.info('Afficher les téléchargements', 'lib\screens\home_screen_final');
  }

  void _openPlaylist(Playlist playlist) {
    Logger.info('Ouverture de la playlist: ${playlist.name}', 'lib\screens\home_screen_final');
  }

  /// Générer des chansons de démonstration
  List<Song> _generateSampleSongs() {
    return [
      Song(
        id: '1',
        title: 'Bohemian Rhapsody',
        artist: 'Queen',
        album: 'A Night at the Opera',
        albumArt: 'assets/images/bohemian.jpg',
        duration: 355000,
        filePath: 'https://example.com/bohemian.mp3',
        genre: 'Rock',
        year: 1975,
        rating: 4.8,
        playCount: 1250000,
        isFavorite: true,
        addedDate: DateTime.now().subtract(const Duration(days: 30)),
        lastPlayed: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      Song(
        id: '2',
        title: 'Shape of You',
        artist: 'Ed Sheeran',
        album: '÷ (Divide)',
        albumArt: 'assets/images/shape_of_you.jpg',
        duration: 233000,
        filePath: 'https://example.com/shape_of_you.mp3',
        genre: 'Pop',
        year: 2017,
        rating: 4.2,
        playCount: 2100000,
        isFavorite: false,
        addedDate: DateTime.now().subtract(const Duration(days: 15)),
        lastPlayed: DateTime.now().subtract(const Duration(days: 1)),
      ),
      Song(
        id: '3',
        title: 'Blinding Lights',
        artist: 'The Weeknd',
        album: 'After Hours',
        albumArt: 'assets/images/blinding_lights.jpg',
        duration: 200000,
        filePath: 'https://example.com/blinding_lights.mp3',
        genre: 'Pop',
        year: 2020,
        rating: 4.5,
        playCount: 3500000,
        isFavorite: true,
        addedDate: DateTime.now().subtract(const Duration(days: 7)),
        lastPlayed: DateTime.now().subtract(const Duration(hours: 6)),
      ),
      Song(
        id: '4',
        title: 'Hotel California',
        artist: 'Eagles',
        album: 'Hotel California',
        albumArt: 'assets/images/hotel_california.jpg',
        duration: 391000,
        filePath: 'https://example.com/hotel_california.mp3',
        genre: 'Rock',
        year: 1976,
        rating: 4.7,
        playCount: 980000,
        isFavorite: false,
        addedDate: DateTime.now().subtract(const Duration(days: 20)),
        lastPlayed: DateTime.now().subtract(const Duration(days: 3)),
      ),
      Song(
        id: '5',
        title: 'Levitating',
        artist: 'Dua Lipa',
        album: 'Future Nostalgia',
        albumArt: 'assets/images/levitating.jpg',
        duration: 203000,
        filePath: 'https://example.com/levitating.mp3',
        genre: 'Pop',
        year: 2020,
        rating: 4.3,
        playCount: 1800000,
        isFavorite: false,
        addedDate: DateTime.now().subtract(const Duration(days: 10)),
        lastPlayed: DateTime.now().subtract(const Duration(hours: 12)),
      ),
    ];
  }

  /// Générer des playlists de démonstration
  List<Playlist> _generateSamplePlaylists() {
    return [
      Playlist(
        id: '1',
        name: 'Mes Favoris',
        description: 'Toutes mes chansons préférées',
        coverImage: 'assets/images/favorites.jpg',
        songs: _generateSampleSongs().where((s) => s.isFavorite).toList(),
        totalSongs: 2,
        totalDuration: 555000,
        createdDate: DateTime.now().subtract(const Duration(days: 30)),
        modifiedDate: DateTime.now().subtract(const Duration(days: 1)),
        createdBy: 'Moi',
      ),
      Playlist(
        id: '2',
        name: 'Rock Classics',
        description: 'Les meilleurs tubes du rock',
        coverImage: 'assets/images/rock_classics.jpg',
        songs: _generateSampleSongs().where((s) => s.genre == 'Rock').toList(),
        totalSongs: 2,
        totalDuration: 746000,
        createdDate: DateTime.now().subtract(const Duration(days: 14)),
        modifiedDate: DateTime.now().subtract(const Duration(days: 2)),
        createdBy: 'Mudoo',
      ),
      Playlist(
        id: '3',
        name: 'Pop Hits 2020',
        description: 'Les tubes pop de 2020',
        coverImage: 'assets/images/pop_hits.jpg',
        songs: _generateSampleSongs().where((s) => s.genre == 'Pop').toList(),
        totalSongs: 3,
        totalDuration: 636000,
        createdDate: DateTime.now().subtract(const Duration(days: 7)),
        modifiedDate: DateTime.now().subtract(const Duration(hours: 6)),
        createdBy: 'Mudoo',
      ),
      Playlist(
        id: '4',
        name: 'Chill Vibes',
        description: 'Musique relaxante pour se détendre',
        coverImage: 'assets/images/chill_vibes.jpg',
        songs: _generateSampleSongs().take(2).toList(),
        totalSongs: 2,
        totalDuration: 588000,
        createdDate: DateTime.now().subtract(const Duration(days: 21)),
        modifiedDate: DateTime.now().subtract(const Duration(days: 4)),
        createdBy: 'Moi',
      ),
    ];
  }
}

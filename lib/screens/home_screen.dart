import 'package:flutter/material.dart';
import '../models/audio_model.dart';
import '../services/audio_service.dart';
import '../services/recommendation_service.dart';
import '../widgets/audio_card.dart';
import '../core/utils.dart';

/// Écran d'accueil principal de Mudoo
/// Affiche les recommandations, chansons récentes, et playlists populaires
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> 
    with AutomaticKeepAliveClientMixin {
  late AudioService _audioService;
  late RecommendationService _recommendationService;
  
  List<Song> _recommendedSongs = [];
  List<Song> _recentSongs = [];
  List<Song> _popularSongs = [];
  bool _isLoading = true;
  String _selectedMood = 'energetic';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _audioService = AudioService();
    _recommendationService = RecommendationService();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      // Charger les recommandations basées sur l'historique
      final recommendations = await _recommendationService.getRecommendationsBasedOnHistory([]);
      
      // Charger les chansons récentes (simulées)
      final recentSongs = await _audioService.scanLocalFiles();
      recentSongs.sort((a, b) => b.addedDate.compareTo(a.addedDate));
      
      // Charger les chansons populaires (simulées)
      final popularSongs = List<Song>.from(recommendations);
      popularSongs.sort((a, b) => b.playCount.compareTo(a.playCount));
      
      // Charger les recommandations basées sur l'humeur
      final moodRecommendations = await _recommendationService.getMoodBasedRecommendations(_selectedMood);
      
      setState(() {
        _recommendedSongs = moodRecommendations.take(5).toList();
        _recentSongs = recentSongs.take(10).toList();
        _popularSongs = popularSongs.take(8).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Header avec gradient
          _buildHeader(),
          
          // Contenu principal
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            // Mood selector
            _buildMoodSelector(),
            
            // Recommended songs
            _buildSection(
              'Recommandé pour vous',
              _recommendedSongs,
              isHorizontal: true,
            ),
            
            // Recent songs
            _buildSection(
              'Récemment ajouté',
              _recentSongs,
              isHorizontal: false,
            ),
            
            // Popular songs
            _buildSection(
              'Populaire',
              _popularSongs,
              isHorizontal: true,
            ),
            
            // Quick actions
            _buildQuickActions(),
            
            // Bottom padding
            const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
          ],
        ],
      ),
    );
  }

  /// Construire l'en-tête avec gradient
  Widget _buildHeader() {
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      backgroundColor: Colors.transparent,
      flexibleSpace: FlexibleSpaceBar(
        title: const Text(
          'Mudoo',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 28,
          ),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: AppUtils.getTimeBasedGradient(),
            ),
          ),
        ),
      ),
      actions: [
        IconButton(
          onPressed: _showSearch,
          icon: const Icon(Icons.search, color: Colors.white),
        ),
        IconButton(
          onPressed: _showNotifications,
          icon: const Icon(Icons.notifications_none, color: Colors.white),
        ),
      ],
    );
  }

  /// Construire le sélecteur d'humeur
  Widget _buildMoodSelector() {
    final moods = [
      {'name': 'energetic', 'icon': Icons.flash_on, 'color': Colors.orange},
      {'name': 'happy', 'icon': Icons.sentiment_very_satisfied, 'color': Colors.yellow},
      {'name': 'relaxed', 'icon': Icons.spa, 'color': Colors.green},
      {'name': 'focused', 'icon': Icons.psychology, 'color': Colors.blue},
      {'name': 'sad', 'icon': Icons.sentiment_very_dissatisfied, 'color': Colors.purple},
    ];

    return SliverToBoxAdapter(
      child: Container(
        height: 80,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Comment vous sentez-vous ?',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: moods.length,
                itemBuilder: (context, index) {
                  final mood = moods[index];
                  final isSelected = _selectedMood == mood['name'];
                  
                  return Container(
                    margin: const EdgeInsets.only(right: 12),
                    child: InkWell(
                      onTap: () => _selectMood(mood['name'] as String),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected 
                              ? mood['color'] as Color
                              : const Color(0xFF2D2D44),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected 
                                ? (mood['color'] as Color).withValues(alpha: 0.5)
                                : Colors.transparent,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              mood['icon'] as IconData,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              mood['name'] as String,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Construire une section de chansons
  Widget _buildSection(String title, List<Song> songs, {bool isHorizontal = true}) {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (songs.length > (isHorizontal ? 5 : 5))
                  TextButton(
                    onPressed: () => _showMore(title, songs),
                    child: const Text(
                      'Voir tout',
                      style: TextStyle(color: Color(0xFF6C5CE7)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            
            if (isHorizontal)
              SizedBox(
                height: 200,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: songs.length,
                  itemBuilder: (context, index) {
                    return Container(
                      width: 160,
                      margin: const EdgeInsets.only(right: 12),
                      child: GridAudioCard(
                        song: songs[index],
                        onTap: () => _playSong(songs[index]),
                        onPlay: () => _playSong(songs[index]),
                        isPlaying: _audioService.currentSong?.id == songs[index].id,
                      ),
                    );
                  },
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: songs.length,
                itemBuilder: (context, index) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: CompactAudioCard(
                      song: songs[index],
                      index: index + 1,
                      onTap: () => _playSong(songs[index]),
                      onPlay: () => _playSong(songs[index]),
                      isPlaying: _audioService.currentSong?.id == songs[index].id,
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Construire les actions rapides
  Widget _buildQuickActions() {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Actions rapides',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildQuickAction(
                    'Mélange aléatoire',
                    Icons.shuffle,
                    Colors.purple,
                    () => _playShuffle(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildQuickAction(
                    'Favoris',
                    Icons.favorite,
                    Colors.red,
                    () => _showFavorites(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildQuickAction(
                    'Téléchargements',
                    Icons.download,
                    Colors.green,
                    () => _showDownloads(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Construire une action rapide
  Widget _buildQuickAction(String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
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
    );
  }

  /// Sélectionner une humeur
  void _selectMood(String mood) {
    setState(() => _selectedMood = mood);
    _loadData();
  }

  /// Jouer une chanson
  void _playSong(Song song) {
    _audioService.playSong(song, queue: _recommendedSongs);
  }

  /// Jouer en mélange aléatoire
  void _playShuffle() {
    final allSongs = [..._recommendedSongs, ..._recentSongs, ..._popularSongs];
    allSongs.shuffle();
    if (allSongs.isNotEmpty) {
      _audioService.playSong(allSongs.first, queue: allSongs);
    }
  }

  /// Afficher la recherche
  void _showSearch() {
    // Navigation vers l'écran de recherche
  }

  /// Afficher les notifications
  void _showNotifications() {
    // Afficher les notifications
  }

  /// Afficher plus de chansons
  void _showMore(String title, List<Song> songs) {
    // Navigation vers la liste complète
  }

  /// Afficher les favoris
  void _showFavorites() {
    // Navigation vers les favoris
  }

  /// Afficher les téléchargements
  void _showDownloads() {
    // Navigation vers les téléchargements
  }
}

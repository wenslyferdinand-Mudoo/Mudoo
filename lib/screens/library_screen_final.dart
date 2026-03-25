import 'package:flutter/material.dart';
import '../models/audio_model.dart';
import '../services/audio_service.dart';
import '../core/utils.dart';
import '../widgets/audio_card.dart';
import '../core/logger.dart';

/// Écran de la bibliothèque musicale
/// Affiche toute la musique de l'utilisateur avec recherche et filtres
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({Key? key}) : super(key: key);

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with TickerProviderStateMixin {
  late AudioService _audioService;
  late AnimationController _fabController;
  late AnimationController _searchController;
  late AnimationController _filterController;
  late Animation<double> _fabAnimation;
  late Animation<Offset> _searchAnimation;
  late Animation<Offset> _filterAnimation;
  
  // États
  List<Song> _allSongs = [];
  List<Song> _filteredSongs = [];
  List<Song> _favoriteSongs = [];
  List<String> _genres = [];
  String _searchQuery = '';
  String _selectedGenre = 'Tous';
  bool _isGridView = true;
  bool _isSearchVisible = false;
  bool _isFilterVisible = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _audioService = AudioService();
    
    // Animation controllers
    _fabController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _searchController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _filterController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    
    // Animations
    _fabAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fabController,
      curve: Curves.elasticOut,
    ));
    
    _searchAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _searchController,
      curve: Curves.easeOutCubic,
    ));
    
    _filterAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _filterController,
      curve: Curves.easeOutCubic,
    ));
    
    _loadLibraryData();
    _startAnimations();
  }

  @override
  void dispose() {
    _fabController.dispose();
    _searchController.dispose();
    _filterController.dispose();
    super.dispose();
  }

  void _startAnimations() {
    _fabController.forward();
  }

  Future<void> _loadLibraryData() async {
    setState(() => _isLoading = true);
    
    try {
      // Simuler le chargement des données
      await Future.delayed(const Duration(milliseconds: 1000));
      
      // Générer des données de démonstration
      _allSongs = _generateSampleSongs();
      _favoriteSongs = _allSongs.where((song) => song.isFavorite).toList();
      
      // Extraire les genres uniques
      _genres = ['Tous', ..._allSongs.map((song) => song.genre).toSet().toList()..sort()];
      
      _filteredSongs = List.from(_allSongs);
      
      setState(() => _isLoading = false);
    } catch (e) {
      setState(() => _isLoading = false);
      Logger.info('Erreur lors du chargement de la bibliothèque: $e', 'lib\screens\library_screen_final');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C1C2E),
      body: Column(
        children: [
          // Header avec recherche et filtres
          _buildHeader(),
          
          // Barre de recherche animée
          _buildSearchBar(),
          
          // Filtres animés
          _buildFilterBar(),
          
          // Contenu principal
          Expanded(
            child: _isLoading 
                ? _buildLoadingState()
                : _buildContent(),
          ),
        ],
      ),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  /// Construire l'en-tête
  Widget _buildHeader() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Titre
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ma Bibliothèque',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_allSongs.length} chansons • ${_favoriteSongs.length} favoris',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            
            // Actions rapides
            Row(
              children: [
                // Bouton recherche
                IconButton(
                  onPressed: _toggleSearch,
                  icon: Icon(
                    _isSearchVisible ? Icons.close : Icons.search,
                    color: Colors.white,
                    size: 24,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: _isSearchVisible 
                        ? const Color(0xFF6C5CE7)
                        : const Color(0xFF2D2D44),
                  ),
                ),
                
                const SizedBox(width: 8),
                
                // Bouton filtres
                IconButton(
                  onPressed: _toggleFilter,
                  icon: Icon(
                    _isFilterVisible ? Icons.close : Icons.filter_list,
                    color: Colors.white,
                    size: 24,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: _isFilterVisible 
                        ? const Color(0xFF6C5CE7)
                        : const Color(0xFF2D2D44),
                  ),
                ),
                
                const SizedBox(width: 8),
                
                // Toggle view
                IconButton(
                  onPressed: _toggleView,
                  icon: Icon(
                    _isGridView ? Icons.view_list : Icons.grid_view,
                    color: Colors.white,
                    size: 24,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFF2D2D44),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Construire la barre de recherche
  Widget _buildSearchBar() {
    return SlideTransition(
      position: _searchAnimation,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF2D2D44),
          borderRadius: BorderRadius.circular(12),
        ),
        child: TextField(
          onChanged: _onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Rechercher une chanson, artiste, album...',
            hintStyle: const TextStyle(
              color: Colors.white54,
              fontSize: 14,
            ),
            prefixIcon: const Icon(
              Icons.search,
              color: Colors.white70,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    onPressed: _clearSearch,
                    icon: const Icon(
                      Icons.clear,
                      color: Colors.white70,
                    ),
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  /// Construire la barre de filtres
  Widget _buildFilterBar() {
    return SlideTransition(
      position: _filterAnimation,
      child: Container(
        margin: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Filtrer par genre',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _genres.length,
                itemBuilder: (context, index) {
                  final genre = _genres[index];
                  final isSelected = _selectedGenre == genre;
                  
                  return Container(
                    margin: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(
                        genre,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      selected: isSelected,
                      onSelected: (selected) => _selectGenre(genre),
                      backgroundColor: const Color(0xFF2D2D44),
                      selectedColor: AppUtils.getGenreColor(genre),
                      checkmarkColor: Colors.white,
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
            'Chargement de votre bibliothèque...',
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
    if (_filteredSongs.isEmpty) {
      return _buildEmptyState();
    }
    
    return RefreshIndicator(
      onRefresh: _loadLibraryData,
      color: const Color(0xFF6C5CE7),
      child: _isGridView ? _buildGridView() : _buildListView(),
    );
  }

  /// Construire l'état vide
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _searchQuery.isNotEmpty ? Icons.search_off : Icons.library_music,
            color: Colors.white24,
            size: 80,
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty 
                ? 'Aucun résultat pour "$_searchQuery"'
                : 'Votre bibliothèque est vide',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty 
                ? 'Essayez une autre recherche'
                : 'Ajoutez des chansons pour commencer',
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  /// Construire la vue grille
  Widget _buildGridView() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.8,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: _filteredSongs.length,
      itemBuilder: (context, index) {
        final song = _filteredSongs[index];
        return Stack(
          children: [
            GridAudioCard(
              song: song,
              onTap: () => _playSong(song),
              onPlay: () => _playSong(song),
              isPlaying: _audioService.currentState.currentSong?.id == song.id,
            ),
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () => _toggleFavorite(song),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    song.isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: song.isFavorite ? Colors.red : Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Construire la vue liste
  Widget _buildListView() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredSongs.length,
      itemBuilder: (context, index) {
        final song = _filteredSongs[index];
        return Row(
          children: [
            // Card principale
            Expanded(
              child: CompactAudioCard(
                song: song,
                index: index + 1,
                onTap: () => _playSong(song),
                onPlay: () => _playSong(song),
                isPlaying: _audioService.currentState.currentSong?.id == song.id,
              ),
            ),
            // Bouton favori
            IconButton(
              onPressed: () => _toggleFavorite(song),
              icon: Icon(
                song.isFavorite ? Icons.favorite : Icons.favorite_border,
                color: song.isFavorite ? Colors.red : Colors.white70,
              ),
            ),
          ],
        );
      },
    );
  }

  /// Construire le FAB
  Widget _buildFloatingActionButton() {
    return ScaleTransition(
      scale: _fabAnimation,
      child: FloatingActionButton(
        onPressed: _showAddOptions,
        backgroundColor: const Color(0xFF6C5CE7),
        child: const Icon(
          Icons.add,
          color: Colors.white,
        ),
      ),
    );
  }

  /// Actions utilisateur
  void _toggleSearch() {
    setState(() {
      _isSearchVisible = !_isSearchVisible;
      if (!_isSearchVisible) {
        _searchQuery = '';
        _applyFilters();
      }
    });
    
    if (_isSearchVisible) {
      _searchController.forward();
    } else {
      _searchController.reverse();
    }
  }

  void _toggleFilter() {
    setState(() {
      _isFilterVisible = !_isFilterVisible;
    });
    
    if (_isFilterVisible) {
      _filterController.forward();
    } else {
      _filterController.reverse();
    }
  }

  void _toggleView() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });
    _applyFilters();
  }

  void _clearSearch() {
    setState(() {
      _searchQuery = '';
    });
    _applyFilters();
  }

  void _selectGenre(String genre) {
    setState(() {
      _selectedGenre = genre;
    });
    _applyFilters();
  }

  void _applyFilters() {
    setState(() {
      _filteredSongs = _allSongs.where((song) {
        // Filtre de recherche
        bool matchesSearch = _searchQuery.isEmpty ||
            song.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            song.artist.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            song.album.toLowerCase().contains(_searchQuery.toLowerCase());
        
        // Filtre de genre
        bool matchesGenre = _selectedGenre == 'Tous' || song.genre == _selectedGenre;
        
        return matchesSearch && matchesGenre;
      }).toList();
    });
  }

  void _playSong(Song song) {
    _audioService.playSong(song, queue: _filteredSongs);
  }

  void _toggleFavorite(Song song) {
    final updatedSong = song.copyWith(isFavorite: !song.isFavorite);
    
    setState(() {
      final index = _allSongs.indexWhere((s) => s.id == song.id);
      if (index != -1) {
        _allSongs[index] = updatedSong;
      }
      
      final filteredIndex = _filteredSongs.indexWhere((s) => s.id == song.id);
      if (filteredIndex != -1) {
        _filteredSongs[filteredIndex] = updatedSong;
      }
      
      if (updatedSong.isFavorite) {
        _favoriteSongs.add(updatedSong);
      } else {
        _favoriteSongs.removeWhere((s) => s.id == song.id);
      }
    });
    
    // Afficher une notification
    AppUtils.showSnackBar(
      context,
      updatedSong.isFavorite ? 'Ajouté aux favoris' : 'Retiré des favoris',
      isError: false,
    );
  }

  void _showAddOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF2D2D44),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildAddOptionsSheet(),
    );
  }

  /// Construire la feuille d'options d'ajout
  Widget _buildAddOptionsSheet() {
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
          
          const Text(
            'Ajouter de la musique',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          
          // Options d'ajout
          ListTile(
            leading: const Icon(Icons.folder, color: Color(0xFF6C5CE7)),
            title: const Text('Importer depuis le téléphone'),
            subtitle: const Text('Scanner et importer les fichiers audio locaux'),
            onTap: () {
              Navigator.pop(context);
              // Importer depuis le téléphone
            },
          ),
          ListTile(
            leading: const Icon(Icons.cloud_download, color: Color(0xFF6C5CE7)),
            title: const Text('Télécharger depuis le cloud'),
            subtitle: const Text('Connecter vos services de streaming'),
            onTap: () {
              Navigator.pop(context);
              // Télécharger depuis le cloud
            },
          ),
          ListTile(
            leading: const Icon(Icons.create_new_folder, color: Color(0xFF6C5CE7)),
            title: const Text('Créer une playlist'),
            subtitle: const Text('Organiser votre musique'),
            onTap: () {
              Navigator.pop(context);
              // Créer une playlist
            },
          ),
        ],
      ),
    );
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
        title: 'Take Five',
        artist: 'Dave Brubeck',
        album: 'Time Out',
        albumArt: 'assets/images/take_five.jpg',
        duration: 324000,
        filePath: 'https://example.com/take_five.mp3',
        genre: 'Jazz',
        year: 1959,
        rating: 4.6,
        playCount: 650000,
        isFavorite: false,
        addedDate: DateTime.now().subtract(const Duration(days: 25)),
        lastPlayed: DateTime.now().subtract(const Duration(days: 5)),
      ),
      Song(
        id: '6',
        title: 'Clair de Lune',
        artist: 'Claude Debussy',
        album: 'Suite Bergamasque',
        albumArt: 'assets/images/clair_de_lune.jpg',
        duration: 300000,
        filePath: 'https://example.com/clair_de_lune.mp3',
        genre: 'Classical',
        year: 1905,
        rating: 4.9,
        playCount: 890000,
        isFavorite: true,
        addedDate: DateTime.now().subtract(const Duration(days: 12)),
        lastPlayed: DateTime.now().subtract(const Duration(hours: 8)),
      ),
      Song(
        id: '7',
        title: 'Strobe',
        artist: 'Deadmau5',
        album: 'For Lack of a Better Name',
        albumArt: 'assets/images/strobe.jpg',
        duration: 640000,
        filePath: 'https://example.com/strobe.mp3',
        genre: 'Electronic',
        year: 2009,
        rating: 4.4,
        playCount: 1200000,
        isFavorite: false,
        addedDate: DateTime.now().subtract(const Duration(days: 18)),
        lastPlayed: DateTime.now().subtract(const Duration(days: 2)),
      ),
      Song(
        id: '8',
        title: 'Lose Yourself',
        artist: 'Eminem',
        album: '8 Mile',
        albumArt: 'assets/images/lose_yourself.jpg',
        duration: 326000,
        filePath: 'https://example.com/lose_yourself.mp3',
        genre: 'Hip-hop',
        year: 2002,
        rating: 4.7,
        playCount: 2800000,
        isFavorite: true,
        addedDate: DateTime.now().subtract(const Duration(days: 8)),
        lastPlayed: DateTime.now().subtract(const Duration(hours: 4)),
      ),
    ];
  }
}

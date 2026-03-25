import 'package:flutter/material.dart';
import '../models/audio_model.dart';
import '../services/audio_service.dart';
import '../widgets/audio_card.dart';
import '../core/utils.dart';

/// Écran de la bibliothèque musicale
/// Affiche les chansons, albums, artistes et playlists
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({Key? key}) : super(key: key);

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late AudioService _audioService;
  late TabController _tabController;

  List<Song> _allSongs = [];
  List<Album> _albums = [];
  List<Artist> _artists = [];
  List<Playlist> _playlists = [];
  List<Song> _favorites = [];

  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedFilter = 'all';
  final List<String> _filters = ['all', 'recent', 'favorites', 'downloaded'];

  @override
  void initState() {
    super.initState();
    _audioService = AudioService();
    _tabController = TabController(length: 5, vsync: this);
    _loadLibraryData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadLibraryData() async {
    setState(() => _isLoading = true);

    try {
      // Charger les chansons
      final songs = await _audioService.scanLocalFiles();

      // Créer des albums et artistes simulés
      final albums = _createAlbumsFromSongs(songs);
      final artists = _createArtistsFromSongs(songs);
      final playlists = _createSamplePlaylists();

      // Filtrer les favoris
      final favorites = songs.where((song) => song.isFavorite).toList();

      setState(() {
        _allSongs = songs;
        _albums = albums;
        _artists = artists;
        _playlists = playlists;
        _favorites = favorites;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  List<Album> _createAlbumsFromSongs(List<Song> songs) {
    final Map<String, List<Song>> albumMap = {};

    for (final song in songs) {
      final albumKey = '${song.album}-${song.artist}';
      albumMap.putIfAbsent(albumKey, () => []).add(song);
    }

    return albumMap.entries.map((entry) {
      final songs = entry.value;
      final firstSong = songs.first;
      return Album(
        id: 'album_${firstSong.album}',
        title: firstSong.album,
        artist: firstSong.artist,
        albumArt: firstSong.albumArt,
        year: 0,
        totalTracks: songs.length,
        totalDuration: songs.fold<int>(0, (sum, song) => sum + song.duration),
        genre: firstSong.genre,
        rating:
            songs.fold<double>(0, (sum, song) => sum + song.rating) /
            songs.length,
        songs: songs,
        addedDate: firstSong.addedDate,
      );
    }).toList();
  }

  List<Artist> _createArtistsFromSongs(List<Song> songs) {
    final Map<String, List<Song>> artistMap = {};

    for (final song in songs) {
      artistMap.putIfAbsent(song.artist, () => []).add(song);
    }

    return artistMap.entries.map((entry) {
      final songs = entry.value;
      final albums = _createAlbumsFromSongs(songs);
      final genres = songs.map((song) => song.genre).toSet().toList();

      return Artist(
        id: 'artist_${entry.key}',
        name: entry.key,
        image: 'assets/images/artist_${entry.key}.jpg',
        bio: 'Artiste musical avec ${songs.length} chansons',
        totalAlbums: albums.length,
        totalSongs: songs.length,
        genres: genres,
        albums: albums,
        addedDate: songs.first.addedDate,
      );
    }).toList();
  }

  List<Playlist> _createSamplePlaylists() {
    final now = DateTime.now();
    return [
      Playlist(
        id: 'playlist_1',
        name: 'Mes favoris',
        description: 'Toutes mes chansons préférées',
        coverImage: 'assets/images/playlist_favorites.jpg',
        songs: _favorites,
        totalSongs: _favorites.length,
        totalDuration: _favorites.fold<int>(
          0,
          (sum, song) => sum + song.duration,
        ),
        createdDate: now.subtract(const Duration(days: 30)),
        modifiedDate: now,
        createdBy: 'Moi',
      ),
      Playlist(
        id: 'playlist_2',
        name: 'Mix du moment',
        description: 'Les chansons populaires du moment',
        coverImage: 'assets/images/playlist_trending.jpg',
        songs: _allSongs.take(20).toList(),
        totalSongs: 20,
        totalDuration: _allSongs
            .take(20)
            .fold<int>(0, (sum, song) => sum + song.duration),
        createdDate: now.subtract(const Duration(days: 7)),
        modifiedDate: now,
        createdBy: 'Mudoo',
      ),
      Playlist(
        id: 'playlist_3',
        name: 'Chill Vibes',
        description: 'Musique relaxante pour se détendre',
        coverImage: 'assets/images/playlist_chill.jpg',
        songs: _allSongs
            .where(
              (song) => ['Ambient', 'Jazz', 'Classical'].contains(song.genre),
            )
            .toList(),
        totalSongs: 15,
        totalDuration: 0,
        createdDate: now.subtract(const Duration(days: 14)),
        modifiedDate: now,
        createdBy: 'Moi',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Header with search
          _buildHeader(),

          // Filter chips
          _buildFilterChips(),

          // Tab bar
          _buildTabBar(),

          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildSongsTab(),
                _buildAlbumsTab(),
                _buildArtistsTab(),
                _buildPlaylistsTab(),
                _buildFavoritesTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Construire l'en-tête avec recherche
  Widget _buildHeader() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bibliothèque',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Search bar
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF2D2D44),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                onChanged: (value) {
                  setState(() => _searchQuery = value);
                },
                decoration: const InputDecoration(
                  hintText: 'Rechercher des chansons, albums, artistes...',
                  hintStyle: TextStyle(color: Colors.white70),
                  prefixIcon: Icon(Icons.search, color: Colors.white70),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Construire les filtres
  Widget _buildFilterChips() {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final isSelected = _selectedFilter == filter;

          return Container(
            margin: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(
                _getFilterLabel(filter),
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white70,
                ),
              ),
              selected: isSelected,
              onSelected: (selected) {
                setState(() => _selectedFilter = filter);
              },
              backgroundColor: const Color(0xFF2D2D44),
              selectedColor: const Color(0xFF6C5CE7),
              checkmarkColor: Colors.white,
            ),
          );
        },
      ),
    );
  }

  /// Construire la barre d'onglets
  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF2D2D44),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: const Color(0xFF6C5CE7),
          borderRadius: BorderRadius.circular(12),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
        tabs: const [
          Tab(text: 'Chansons'),
          Tab(text: 'Albums'),
          Tab(text: 'Artistes'),
          Tab(text: 'Playlists'),
          Tab(text: 'Favoris'),
        ],
      ),
    );
  }

  /// Construire l'onglet des chansons
  Widget _buildSongsTab() {
    final filteredSongs = _filterSongs(_allSongs);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (filteredSongs.isEmpty) {
      return const Center(
        child: Text(
          'Aucune chanson trouvée',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredSongs.length,
      itemBuilder: (context, index) {
        final song = filteredSongs[index];
        return Container(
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
    );
  }

  /// Construire l'onglet des albums
  Widget _buildAlbumsTab() {
    final filteredAlbums = _filterAlbums(_albums);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (filteredAlbums.isEmpty) {
      return const Center(
        child: Text(
          'Aucun album trouvé',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.8,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: filteredAlbums.length,
      itemBuilder: (context, index) {
        final album = filteredAlbums[index];
        return _buildAlbumCard(album);
      },
    );
  }

  /// Construire l'onglet des artistes
  Widget _buildArtistsTab() {
    final filteredArtists = _filterArtists(_artists);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (filteredArtists.isEmpty) {
      return const Center(
        child: Text(
          'Aucun artiste trouvé',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredArtists.length,
      itemBuilder: (context, index) {
        final artist = filteredArtists[index];
        return _buildArtistCard(artist);
      },
    );
  }

  /// Construire l'onglet des playlists
  Widget _buildPlaylistsTab() {
    final filteredPlaylists = _filterPlaylists(_playlists);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (filteredPlaylists.isEmpty) {
      return const Center(
        child: Text(
          'Aucune playlist trouvée',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredPlaylists.length,
      itemBuilder: (context, index) {
        final playlist = filteredPlaylists[index];
        return _buildPlaylistCard(playlist);
      },
    );
  }

  /// Construire l'onglet des favoris
  Widget _buildFavoritesTab() {
    final filteredFavorites = _filterSongs(_favorites);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (filteredFavorites.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_border, color: Colors.white70, size: 64),
            SizedBox(height: 16),
            Text('Aucun favori', style: TextStyle(color: Colors.white70)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredFavorites.length,
      itemBuilder: (context, index) {
        final song = filteredFavorites[index];
        return Container(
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
    );
  }

  /// Construire une carte d'album
  Widget _buildAlbumCard(Album album) {
    return InkWell(
      onTap: () => _openAlbum(album),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF2D2D44),
          borderRadius: BorderRadius.circular(12),
        ),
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
                    album.genre,
                  ).withValues(alpha: 0.3),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(
                        AppUtils.getGenreIcon(album.genre),
                        color: AppUtils.getGenreColor(album.genre),
                        size: 48,
                      ),
                    ),
                    // Album info overlay
                    Positioned(
                      bottom: 8,
                      left: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${album.totalTracks} chansons',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Album info
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      album.title,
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
                      album.artist,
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

  /// Construire une carte d'artiste
  Widget _buildArtistCard(Artist artist) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppUtils.generateColorFromString(
          artist.name,
        ).withValues(alpha: 0.3),
        child: Text(
          artist.name.substring(0, 1).toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Text(
        artist.name,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        '${artist.totalAlbums} albums • ${artist.totalSongs} chansons',
        style: const TextStyle(color: Colors.white70),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.white70),
      onTap: () => _openArtist(artist),
    );
  }

  /// Construire une carte de playlist
  Widget _buildPlaylistCard(Playlist playlist) {
    return ListTile(
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: const Color(0xFF6C5CE7).withValues(alpha: 0.3),
        ),
        child: const Icon(
          Icons.playlist_play,
          color: Color(0xFF6C5CE7),
          size: 24,
        ),
      ),
      title: Text(
        playlist.name,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        '${playlist.totalSongs} chansons • ${AppUtils.formatDuration(playlist.totalDuration)}',
        style: const TextStyle(color: Colors.white70),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.white70),
      onTap: () => _openPlaylist(playlist),
    );
  }

  /// Filtrer les chansons
  List<Song> _filterSongs(List<Song> songs) {
    var filtered = songs;

    // Appliquer le filtre
    switch (_selectedFilter) {
      case 'recent':
        filtered = filtered
            .where(
              (song) => song.addedDate.isAfter(
                DateTime.now().subtract(const Duration(days: 30)),
              ),
            )
            .toList();
        break;
      case 'favorites':
        filtered = filtered.where((song) => song.isFavorite).toList();
        break;
      case 'downloaded':
        // Simuler des chansons téléchargées
        filtered = filtered.take(10).toList();
        break;
    }

    // Appliquer la recherche
    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where(
            (song) =>
                song.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                song.artist.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ) ||
                song.album.toLowerCase().contains(_searchQuery.toLowerCase()),
          )
          .toList();
    }

    return filtered;
  }

  /// Filtrer les albums
  List<Album> _filterAlbums(List<Album> albums) {
    if (_searchQuery.isEmpty) return albums;

    return albums
        .where(
          (album) =>
              album.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              album.artist.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();
  }

  /// Filtrer les artistes
  List<Artist> _filterArtists(List<Artist> artists) {
    if (_searchQuery.isEmpty) return artists;

    return artists
        .where(
          (artist) =>
              artist.name.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();
  }

  /// Filtrer les playlists
  List<Playlist> _filterPlaylists(List<Playlist> playlists) {
    if (_searchQuery.isEmpty) return playlists;

    return playlists
        .where(
          (playlist) =>
              playlist.name.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ) ||
              playlist.description.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ),
        )
        .toList();
  }

  /// Obtenir le label du filtre
  String _getFilterLabel(String filter) {
    switch (filter) {
      case 'all':
        return 'Tout';
      case 'recent':
        return 'Récents';
      case 'favorites':
        return 'Favoris';
      case 'downloaded':
        return 'Téléchargés';
      default:
        return filter;
    }
  }

  /// Jouer une chanson
  void _playSong(Song song) {
    _audioService.playSong(song, queue: _allSongs);
  }

  /// Ouvrir un album
  void _openAlbum(Album album) {
    // Navigation vers les détails de l'album
  }

  /// Ouvrir un artiste
  void _openArtist(Artist artist) {
    // Navigation vers les détails de l'artiste
  }

  /// Ouvrir une playlist
  void _openPlaylist(Playlist playlist) {
    // Navigation vers les détails de la playlist
  }
}

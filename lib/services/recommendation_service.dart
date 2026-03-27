import '../models/audio_model.dart';
import '../core/logger.dart';

/// Service de recommandation basé sur l'IA pour Mudoo
/// Analyse les préférences utilisateur et suggère de la musique
class RecommendationService {
  static final RecommendationService _instance =
      RecommendationService._internal();
  factory RecommendationService() => _instance;
  RecommendationService._internal();

  /// Obtenir des recommandations basées sur l'historique d'écoute
  Future<List<Song>> getRecommendationsBasedOnHistory(
    List<Song> listeningHistory,
  ) async {
    try {
      // Simuler un algorithme de recommandation
      // En réalité, ceci utiliserait un modèle de machine learning

      final Map<String, int> genreCounts = {};
      final Map<String, int> artistCounts = {};

      // Analyser l'historique pour extraire les préférences
      for (final song in listeningHistory) {
        genreCounts[song.genre] = (genreCounts[song.genre] ?? 0) + 1;
        artistCounts[song.artist] = (artistCounts[song.artist] ?? 0) + 1;
      }

      // Générer des recommandations basées sur les genres et artistes préférés
      final recommendations = <Song>[];
      final sampleSongs = _generateSampleSongs();

      // Trier les genres par popularité
      final sortedGenres = genreCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      // Ajouter des chansons des genres préférés
      for (final genreEntry in sortedGenres.take(3)) {
        final genreSongs = sampleSongs
            .where(
              (song) =>
                  song.genre.toLowerCase() == genreEntry.key.toLowerCase(),
            )
            .toList();

        recommendations.addAll(genreSongs.take(2));
      }

      // Ajouter des chansons des artistes préférés
      final sortedArtists = artistCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      for (final artistEntry in sortedArtists.take(2)) {
        final artistSongs = sampleSongs
            .where(
              (song) =>
                  song.artist.toLowerCase() == artistEntry.key.toLowerCase(),
            )
            .toList();

        recommendations.addAll(artistSongs.take(1));
      }

      return recommendations.take(10).toList();
    } catch (e) {
      Logger.info(
        'Erreur lors de la génération des recommandations: $e',
        'lib\services\recommendation_service',
      );
      return [];
    }
  }

  /// Obtenir des recommandations basées sur une chanson actuelle
  Future<List<Song>> getSimilarSongs(Song currentSong) async {
    try {
      final sampleSongs = _generateSampleSongs();

      // Filtrer par genre et artiste similaires
      final similarSongs = sampleSongs.where((song) {
        return song.id != currentSong.id &&
            (song.genre.toLowerCase() == currentSong.genre.toLowerCase() ||
                song.artist.toLowerCase() == currentSong.artist.toLowerCase());
      }).toList();

      // Trier par rating et playCount
      similarSongs.sort((a, b) {
        final scoreA = a.rating * 100 + a.playCount / 100;
        final scoreB = b.rating * 100 + b.playCount / 100;
        return scoreB.compareTo(scoreA);
      });

      return similarSongs.take(5).toList();
    } catch (e) {
      Logger.info(
        'Erreur lors de la recherche de chansons similaires: $e',
        'lib\services\recommendation_service',
      );
      return [];
    }
  }

  /// Obtenir des recommandations par humeur
  Future<List<Song>> getMoodBasedRecommendations(String mood) async {
    try {
      final sampleSongs = _generateSampleSongs();

      // Mapper les humeurs aux genres
      final Map<String, List<String>> moodToGenres = {
        'happy': ['Pop', 'Electronic', 'Dance'],
        'sad': ['Ambient', 'Classical', 'Jazz'],
        'energetic': ['Rock', 'Hip-Hop', 'Electronic'],
        'relaxed': ['Ambient', 'Jazz', 'Classical'],
        'focused': ['Classical', 'Ambient', 'Electronic'],
      };

      final targetGenres = moodToGenres[mood.toLowerCase()] ?? ['Pop'];

      final moodSongs = sampleSongs.where((song) {
        return targetGenres.any(
          (genre) => song.genre.toLowerCase() == genre.toLowerCase(),
        );
      }).toList();

      return moodSongs.take(8).toList();
    } catch (e) {
      Logger.info(
        'Erreur lors des recommandations par humeur: $e',
        'lib\services\recommendation_service',
      );
      return [];
    }
  }

  /// Obtenir des recommandations basées sur le moment de la journée
  Future<List<Song>> getTimeBasedRecommendations() async {
    try {
      final hour = DateTime.now().hour;
      final sampleSongs = _generateSampleSongs();

      List<String> targetGenres;

      if (hour >= 6 && hour < 12) {
        // Matin: musique énergique
        targetGenres = ['Pop', 'Electronic', 'Rock'];
      } else if (hour >= 12 && hour < 18) {
        // Après-midi: variété
        targetGenres = ['Pop', 'Hip-Hop', 'Electronic'];
      } else if (hour >= 18 && hour < 22) {
        // Soir: musique relaxante
        targetGenres = ['Jazz', 'Ambient', 'Electronic'];
      } else {
        // Nuit: musique calme
        targetGenres = ['Ambient', 'Classical', 'Jazz'];
      }

      final timeSongs = sampleSongs.where((song) {
        return targetGenres.any(
          (genre) => song.genre.toLowerCase() == genre.toLowerCase(),
        );
      }).toList();

      return timeSongs.take(10).toList();
    } catch (e) {
      Logger.info(
        'Erreur lors des recommandations temporelles: $e',
        'lib\services\recommendation_service',
      );
      return [];
    }
  }

  /// Analyser les préférences utilisateur
  Future<Map<String, dynamic>> analyzeUserPreferences(
    List<Song> listeningHistory,
  ) async {
    try {
      final Map<String, int> genreCounts = {};
      final Map<String, int> artistCounts = {};
      final Map<String, int> albumCounts = {};

      int totalPlayTime = 0;
      double totalRating = 0;
      int favoriteCount = 0;

      // Analyser les données
      for (final song in listeningHistory) {
        genreCounts[song.genre] = (genreCounts[song.genre] ?? 0) + 1;
        artistCounts[song.artist] = (artistCounts[song.artist] ?? 0) + 1;
        albumCounts[song.album] = (albumCounts[song.album] ?? 0) + 1;

        totalPlayTime += song.duration;
        totalRating += song.rating;

        if (song.isFavorite) favoriteCount++;
      }

      // Trouver les favoris
      final topGenre = genreCounts.entries.isNotEmpty
          ? genreCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key
          : 'Unknown';

      final topArtist = artistCounts.entries.isNotEmpty
          ? artistCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key
          : 'Unknown';

      final topAlbum = albumCounts.entries.isNotEmpty
          ? albumCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key
          : 'Unknown';

      return {
        'totalSongs': listeningHistory.length,
        'totalPlayTime': totalPlayTime,
        'averageRating': listeningHistory.isNotEmpty
            ? totalRating / listeningHistory.length
            : 0.0,
        'favoriteCount': favoriteCount,
        'topGenre': topGenre,
        'topArtist': topArtist,
        'topAlbum': topAlbum,
        'genreDistribution': genreCounts,
        'artistDistribution': artistCounts,
        'listeningHabits': _analyzeListeningHabits(listeningHistory),
      };
    } catch (e) {
      Logger.debug(
        "Erreur lors de l'analyse des préférences: $e",
        'recommendation_service',
      );
      return {};
    }
  }

  /// Analyser les habitudes d'écoute
  Map<String, dynamic> _analyzeListeningHabits(List<Song> listeningHistory) {
    final Map<int, int> hourDistribution = {};
    final Map<String, int> dayDistribution = {};

    for (final song in listeningHistory) {
      final hour = song.lastPlayed.hour;
      final day = [
        'Mon',
        'Tue',
        'Wed',
        'Thu',
        'Fri',
        'Sat',
        'Sun',
      ][song.lastPlayed.weekday - 1];

      hourDistribution[hour] = (hourDistribution[hour] ?? 0) + 1;
      dayDistribution[day] = (dayDistribution[day] ?? 0) + 1;
    }

    // Trouver l'heure et le jour préférés
    final peakHour = hourDistribution.entries.isNotEmpty
        ? hourDistribution.entries
              .reduce((a, b) => a.value > b.value ? a : b)
              .key
        : 12;

    final peakDay = dayDistribution.entries.isNotEmpty
        ? dayDistribution.entries
              .reduce((a, b) => a.value > b.value ? a : b)
              .key
        : 'Mon';

    return {
      'peakHour': peakHour,
      'peakDay': peakDay,
      'hourDistribution': hourDistribution,
      'dayDistribution': dayDistribution,
    };
  }

  /// Générer des chansons d'exemple pour la démo
  List<Song> _generateSampleSongs() {
    final now = DateTime.now();
    return [
      Song(
        id: '1',
        title: 'Midnight Dreams',
        artist: 'Luna Echo',
        album: 'Nocturne',
        albumArt: 'assets/images/album1.jpg',
        duration: 240000,
        filePath: '/music/midnight_dreams.mp3',
        genre: 'Electronic',
        year: 2023,
        rating: 4.5,
        playCount: 1250,
        isFavorite: true,
        addedDate: now,
        lastPlayed: now.subtract(const Duration(hours: 2)),
        tags: ['chill', 'electronic', 'night'],
      ),
      Song(
        id: '2',
        title: 'Golden Hour',
        artist: 'Sunset Boulevard',
        album: 'California Dreams',
        albumArt: 'assets/images/album2.jpg',
        duration: 180000,
        filePath: '/music/golden_hour.mp3',
        genre: 'Pop',
        year: 2023,
        rating: 4.2,
        playCount: 890,
        isFavorite: false,
        addedDate: now.subtract(const Duration(days: 1)),
        lastPlayed: now.subtract(const Duration(days: 1)),
        tags: ['pop', 'summer', 'upbeat'],
      ),
      Song(
        id: '3',
        title: 'Urban Jungle',
        artist: 'City Lights',
        album: 'Metropolitan',
        albumArt: 'assets/images/album3.jpg',
        duration: 210000,
        filePath: '/music/urban_jungle.mp3',
        genre: 'Hip-Hop',
        year: 2023,
        rating: 4.7,
        playCount: 2100,
        isFavorite: true,
        addedDate: now.subtract(const Duration(days: 2)),
        lastPlayed: now.subtract(const Duration(hours: 6)),
        tags: ['hip-hop', 'urban', 'beat'],
      ),
      Song(
        id: '4',
        title: 'Ocean Waves',
        artist: 'Coastal Dreams',
        album: 'Serenity',
        albumArt: 'assets/images/album4.jpg',
        duration: 300000,
        filePath: '/music/ocean_waves.mp3',
        genre: 'Ambient',
        year: 2023,
        rating: 4.0,
        playCount: 567,
        isFavorite: false,
        addedDate: now.subtract(const Duration(days: 3)),
        lastPlayed: now.subtract(const Duration(days: 1)),
        tags: ['ambient', 'relaxing', 'nature'],
      ),
      Song(
        id: '5',
        title: 'Neon Nights',
        artist: 'Synthwave Masters',
        album: 'Retro Future',
        albumArt: 'assets/images/album5.jpg',
        duration: 195000,
        filePath: '/music/neon_nights.mp3',
        genre: 'Electronic',
        year: 2023,
        rating: 4.6,
        playCount: 1540,
        isFavorite: true,
        addedDate: now.subtract(const Duration(days: 4)),
        lastPlayed: now.subtract(const Duration(hours: 12)),
        tags: ['synthwave', 'retro', '80s'],
      ),
      Song(
        id: '6',
        title: 'Morning Coffee',
        artist: 'Jazz Quartet',
        album: 'Smooth Sessions',
        albumArt: 'assets/images/album6.jpg',
        duration: 270000,
        filePath: '/music/morning_coffee.mp3',
        genre: 'Jazz',
        year: 2023,
        rating: 4.3,
        playCount: 780,
        isFavorite: false,
        addedDate: now.subtract(const Duration(days: 5)),
        lastPlayed: now.subtract(const Duration(days: 2)),
        tags: ['jazz', 'smooth', 'morning'],
      ),
      Song(
        id: '7',
        title: 'Rock Anthem',
        artist: 'Thunder Strike',
        album: 'Power Play',
        albumArt: 'assets/images/album7.jpg',
        duration: 225000,
        filePath: '/music/rock_anthem.mp3',
        genre: 'Rock',
        year: 2023,
        rating: 4.8,
        playCount: 3200,
        isFavorite: true,
        addedDate: now.subtract(const Duration(days: 6)),
        lastPlayed: now.subtract(const Duration(hours: 8)),
        tags: ['rock', 'energy', 'anthem'],
      ),
      Song(
        id: '8',
        title: 'Classical Morning',
        artist: 'Symphony Orchestra',
        album: 'Timeless Classics',
        albumArt: 'assets/images/album8.jpg',
        duration: 360000,
        filePath: '/music/classical_morning.mp3',
        genre: 'Classical',
        year: 2023,
        rating: 4.6,
        playCount: 450,
        isFavorite: false,
        addedDate: now.subtract(const Duration(days: 7)),
        lastPlayed: now.subtract(const Duration(days: 3)),
        tags: ['classical', 'orchestra', 'morning'],
      ),
    ];
  }

  /// Obtenir des chansons basées sur l'humeur
  Future<List<Song>> getMoodBasedSongs(String mood, {int limit = 10}) async {
    // Retourner des chansons simulées basées sur l'humeur
    final allSongs = await getMockRecommendations();
    return allSongs.take(limit).toList();
  }

  /// Obtenir des recommandations de test/mock
  Future<List<Song>> getMockRecommendations() async {
    return _generateSampleSongs();
  }
}

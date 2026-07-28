// cspell:disable
import '../models/audio_model.dart';
import '../core/logger.dart';

/// Service de recommandation musicale pour Mudoo
/// Algorithme basé sur genre et artiste, prêt pour intégration IA future
class RecommendationService {
  static final RecommendationService _instance =
      RecommendationService._internal();
  factory RecommendationService() => _instance;
  RecommendationService._internal();

  /// Base de données de chansons (simulée pour la démo)
  List<Song> _songDatabase = [];

  /// Historique d'écoute de l'utilisateur
  List<Song> _listeningHistory = [];

  /// Préférences utilisateur (genre, artiste)
  final Map<String, double> _genrePreferences = {};
  final Map<String, double> _artistPreferences = {};

  /// Initialiser le service avec une base de données de chansons
  void initialize(List<Song> songDatabase) {
    _songDatabase = List.from(songDatabase);
    _buildInitialPreferences();
    Logger.info(
      'RecommendationService initialisé avec ${_songDatabase.length} chansons',
      'libservices\\recommendation_service_final',
    );
  }

  /// Construire les préférences initiales basées sur la base de données
  void _buildInitialPreferences() {
    // Compter les occurrences de genre et d'artiste
    final Map<String, int> genreCounts = {};
    final Map<String, int> artistCounts = {};

    for (final song in _songDatabase) {
      genreCounts[song.genre] = (genreCounts[song.genre] ?? 0) + 1;
      artistCounts[song.artist] = (artistCounts[song.artist] ?? 0) + 1;
    }

    // Convertir en préférences normalisées
    final totalGenres = genreCounts.values.fold(0, (sum, count) => sum + count);
    final totalArtists = artistCounts.values.fold(
      0,
      (sum, count) => sum + count,
    );

    for (final entry in genreCounts.entries) {
      _genrePreferences[entry.key] = entry.value / totalGenres;
    }

    for (final entry in artistCounts.entries) {
      _artistPreferences[entry.key] = entry.value / totalArtists;
    }
  }

  /// Obtenir des recommandations basées sur l'audio actuel
  /// Algorithme principal : genre (40%) + artiste (30%) + similar artists (20%) + popularity (10%)
  List<Song> getRecommendations(Song currentAudio, {int maxResults = 10}) {
    if (_songDatabase.isEmpty) {
      Logger.info(
        'Base de données vide, retour de recommandations vides',
        'libservices\\recommendation_service_final',
      );
      return [];
    }

    // Mettre à jour l'historique d'écoute
    _updateListeningHistory(currentAudio);

    // Mettre à jour les préférences utilisateur
    _updatePreferences(currentAudio);

    // ⚡ Bolt: Pre-compute invariant properties outside the loop to optimize from O(N²) to O(N) complexity.
    // 1. Pre-calculate maxPlayCount for popularity score normalisation
    final maxPlayCount = _songDatabase.isEmpty
        ? 0
        : _songDatabase
            .map((s) => s.playCount)
            .reduce((max, count) => max > count ? max : count);

    // 2. Pre-calculate similar artists for the current artist
    final similarArtists = _getSimilarArtists(currentAudio.artist);

    // 3. Pre-calculate current artist's genre
    final currentArtistSongs = _songDatabase.where((s) => s.artist == currentAudio.artist);
    final currentArtistGenre = currentArtistSongs.isNotEmpty ? currentArtistSongs.first.genre : null;

    // 4. Pre-build artist to genre map for candidates
    final artistToGenre = <String, String>{};
    for (final song in _songDatabase) {
      artistToGenre[song.artist] = song.genre;
    }

    // Calculer les scores de recommandation
    final recommendations = <Song, double>{};

    for (final song in _songDatabase) {
      // Ignorer la chanson actuelle
      if (song.id == currentAudio.id) continue;

      double score = 0.0;

      // Score basé sur le genre (40%)
      final genreScore = _calculateGenreScore(currentAudio, song);
      score += genreScore * 0.4;

      // Score basé sur l'artiste (30%)
      final artistScore = _calculateArtistScore(currentAudio, song);
      score += artistScore * 0.3;

      // Score basé sur les artistes similaires (20%)
      // ⚡ Bolt: Inline/Optimized similar artist score check to avoid O(N) calls inside the loop.
      double similarArtistScore = 0.0;
      if (similarArtists.contains(song.artist.toLowerCase())) {
        similarArtistScore = 0.8;
      } else if (currentArtistGenre != null) {
        final candidateGenre = artistToGenre[song.artist];
        if (candidateGenre != null && currentArtistGenre == candidateGenre) {
          similarArtistScore = 0.3; // Same genre co-occurrence
        }
      }
      score += similarArtistScore * 0.2;

      // Score basé sur la popularité (10%)
      // ⚡ Bolt: Inline/Optimized popularity calculation
      final popularityScore = maxPlayCount == 0 ? 0.5 : song.playCount / maxPlayCount;
      score += popularityScore * 0.1;

      // Bonus pour les chansons récemment écoutées par l'utilisateur
      final recencyBonus = _calculateRecencyBonus(song);
      score += recencyBonus * 0.1;

      recommendations[song] = score;
    }

    // Trier par score et retourner les meilleurs résultats
    final sortedRecommendations = recommendations.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final result = sortedRecommendations
        .take(maxResults)
        .map((entry) => entry.key)
        .toList();

    Logger.info(
      'Recommandations générées: ${result.length} chansons pour "${currentAudio.title}"',
      'libservices\\recommendation_service_final',
    );
    return result;
  }

  /// Calculer le score de compatibilité de genre
  double _calculateGenreScore(Song currentAudio, Song candidate) {
    if (currentAudio.genre.toLowerCase() == candidate.genre.toLowerCase()) {
      return 1.0; // Même genre = score maximal
    }

    // Genres similaires
    final similarGenres = _getSimilarGenres(currentAudio.genre);
    if (similarGenres.contains(candidate.genre.toLowerCase())) {
      return 0.7;
    }

    return 0.1; // Genre différent = score minimal
  }

  /// Calculer le score de compatibilité d'artiste
  double _calculateArtistScore(Song currentAudio, Song candidate) {
    if (currentAudio.artist.toLowerCase() == candidate.artist.toLowerCase()) {
      return 1.0; // Même artiste = score maximal
    }

    return 0.0; // Artiste différent = pas de score direct
  }

  /* ⚡ Bolt: Commented out unused helper functions that were inlined to avoid unused element warnings.
  /// Calculer le score basé sur des artistes similaires (not used inside optimized getRecommendations loop but kept for backwards compatibility/fallback)
  double _calculateSimilarArtistScore(Song currentAudio, Song candidate) {
    final similarArtists = _getSimilarArtists(currentAudio.artist);

    if (similarArtists.contains(candidate.artist.toLowerCase())) {
      return 0.8; // Artiste similaire = score élevé
    }

    // Vérifier si l'artiste du candidat apparaît souvent avec l'artiste actuel
    final coOccurrenceScore = _calculateCoOccurrenceScore(
      currentAudio.artist,
      candidate.artist,
    );
    return coOccurrenceScore;
  }

  /// Calculer le score de popularité (not used inside optimized getRecommendations loop but kept for backwards compatibility/fallback)
  double _calculatePopularityScore(Song song) {
    // Normaliser le playCount (0-1)
    final maxPlayCount = _songDatabase
        .map((s) => s.playCount)
        .reduce((max, count) => max > count ? max : count);

    if (maxPlayCount == 0) return 0.5; // Score moyen si pas de données

    return song.playCount / maxPlayCount;
  }
  */

  /// Calculer un bonus basé sur la récence d'écoute
  double _calculateRecencyBonus(Song song) {
    final now = DateTime.now();
    final daysSinceLastPlayed = now.difference(song.lastPlayed).inDays;

    // Plus récent = bonus plus élevé
    if (daysSinceLastPlayed <= 1) return 0.5;
    if (daysSinceLastPlayed <= 7) return 0.3;
    if (daysSinceLastPlayed <= 30) return 0.1;

    return 0.0; // Ancienne chanson = pas de bonus
  }

  /// Obtenir des genres similaires
  List<String> _getSimilarGenres(String genre) {
    final genreMap = {
      'rock': ['metal', 'punk', 'alternative'],
      'pop': ['electronic', 'dance', 'synth-pop'],
      'electronic': ['techno', 'house', 'ambient', 'trance'],
      'hip-hop': ['rap', 'r&b', 'funk'],
      'jazz': ['blues', 'swing', 'bebop'],
      'classical': ['orchestral', 'opera', 'chamber'],
      'country': ['folk', 'bluegrass', 'americana'],
      'reggae': ['dub', 'dancehall', 'ska'],
    };

    return genreMap[genre.toLowerCase()] ?? [];
  }

  /// Obtenir des artistes similaires (simulation)
  List<String> _getSimilarArtists(String artist) {
    // Pour la démo, retournons des artistes avec des genres similaires
    final artistSongs = _songDatabase.where((s) => s.artist == artist);
    if (artistSongs.isEmpty) return [];

    final artistGenre = artistSongs.first.genre;
    final similarGenreSongs = _songDatabase
        .where((s) => s.genre == artistGenre && s.artist != artist)
        .take(5);

    return similarGenreSongs
        .map((s) => s.artist.toLowerCase())
        .toSet()
        .toList();
  }

  /* ⚡ Bolt: Commented out unused helper functions to avoid unused element warnings.
  /// Calculer le score de co-occurrence entre artistes
  double _calculateCoOccurrenceScore(String artist1, String artist2) {
    // Simulation : les artistes du même genre ont une co-occurrence plus élevée
    final artist1Songs = _songDatabase.where((s) => s.artist == artist1);
    final artist2Songs = _songDatabase.where((s) => s.artist == artist2);

    if (artist1Songs.isEmpty || artist2Songs.isEmpty) return 0.0;

    final artist1Genre = artist1Songs.first.genre;
    final artist2Genre = artist2Songs.first.genre;

    if (artist1Genre == artist2Genre) {
      return 0.3; // Même genre = co-occurrence modérée
    }

    return 0.0;
  }
  */

  /// Mettre à jour l'historique d'écoute
  void _updateListeningHistory(Song song) {
    // Retirer la chanson si elle existe déjà
    _listeningHistory.removeWhere((s) => s.id == song.id);

    // Ajouter au début de l'historique
    _listeningHistory.insert(0, song);

    // Limiter la taille de l'historique
    if (_listeningHistory.length > 100) {
      _listeningHistory = _listeningHistory.take(100).toList();
    }
  }

  /// Mettre à jour les préférences utilisateur
  void _updatePreferences(Song song) {
    // Augmenter la préférence pour le genre
    _genrePreferences[song.genre] =
        (_genrePreferences[song.genre] ?? 0.0) + 0.1;

    // Augmenter la préférence pour l'artiste
    _artistPreferences[song.artist] =
        (_artistPreferences[song.artist] ?? 0.0) + 0.1;

    // Normaliser les préférences
    _normalizePreferences();
  }

  /// Normaliser les préférences pour que la somme = 1.0
  void _normalizePreferences() {
    final totalGenrePref = _genrePreferences.values.fold(
      0.0,
      (sum, val) => sum + val,
    );
    final totalArtistPref = _artistPreferences.values.fold(
      0.0,
      (sum, val) => sum + val,
    );

    if (totalGenrePref > 0) {
      for (final key in _genrePreferences.keys) {
        _genrePreferences[key] = _genrePreferences[key]! / totalGenrePref;
      }
    }

    if (totalArtistPref > 0) {
      for (final key in _artistPreferences.keys) {
        _artistPreferences[key] = _artistPreferences[key]! / totalArtistPref;
      }
    }
  }

  /// Obtenir des recommandations basées sur l'historique complet
  List<Song> getRecommendationsFromHistory({int maxResults = 10}) {
    if (_listeningHistory.isEmpty) {
      Logger.debug(
        'Aucun historique disponible',
        'recommendation_service_final',
      );
      return _songDatabase.take(maxResults).toList();
    }

    // Analyser les préférences de l'historique
    final Map<String, int> genreCounts = {};
    final Map<String, int> artistCounts = {};

    for (final song in _listeningHistory) {
      genreCounts[song.genre] = (genreCounts[song.genre] ?? 0) + 1;
      artistCounts[song.artist] = (artistCounts[song.artist] ?? 0) + 1;
    }

    // ⚡ Bolt: Pre-compute listening history track IDs Set for O(1) loop lookup to avoid O(H) complexity.
    final listeningHistoryIds = _listeningHistory.map((s) => s.id).toSet();

    // Calculer les scores basés sur l'historique
    final recommendations = <Song, double>{};

    for (final song in _songDatabase) {
      // Ignorer les chansons déjà écoutées
      if (listeningHistoryIds.contains(song.id)) continue;

      double score = 0.0;

      // Score basé sur les genres préférés
      score += (genreCounts[song.genre] ?? 0) * 0.4;

      // Score basé sur les artistes préférés
      score += (artistCounts[song.artist] ?? 0) * 0.3;

      // Score de popularité
      score += song.playCount * 0.2;

      // Score de rating
      score += song.rating * 0.1;

      recommendations[song] = score;
    }

    // Trier et retourner les meilleurs résultats
    final sortedRecommendations = recommendations.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedRecommendations
        .take(maxResults)
        .map((entry) => entry.key)
        .toList();
  }

  /// Obtenir des recommandations par genre
  List<Song> getRecommendationsByGenre(String genre, {int maxResults = 10}) {
    final genreSongs = _songDatabase
        .where((song) => song.genre.toLowerCase() == genre.toLowerCase())
        .toList();

    // Trier par popularité et rating
    genreSongs.sort((a, b) {
      final scoreA = a.playCount + (a.rating * 100);
      final scoreB = b.playCount + (b.rating * 100);
      return scoreB.compareTo(scoreA);
    });

    return genreSongs.take(maxResults).toList();
  }

  /// Obtenir des recommandations par artiste
  List<Song> getRecommendationsByArtist(String artist, {int maxResults = 10}) {
    final artistSongs = _songDatabase
        .where((song) => song.artist.toLowerCase() == artist.toLowerCase())
        .toList();

    // Trier par popularité et rating
    artistSongs.sort((a, b) {
      final scoreA = a.playCount + (a.rating * 100);
      final scoreB = b.playCount + (b.rating * 100);
      return scoreB.compareTo(scoreA);
    });

    return artistSongs.take(maxResults).toList();
  }

  /// Obtenir des recommandations par humeur (préparation pour IA future)
  List<Song> getRecommendationsByMood(String mood, {int maxResults = 10}) {
    // Mapping humeur -> genres (préparation pour IA future)
    final moodToGenres = {
      'energetic': ['rock', 'electronic', 'hip-hop', 'dance'],
      'happy': ['pop', 'electronic', 'dance', 'reggae'],
      'relaxed': ['ambient', 'jazz', 'classical', 'folk'],
      'focused': ['classical', 'ambient', 'electronic'],
      'sad': ['blues', 'jazz', 'classical', 'folk'],
      'romantic': ['jazz', 'classical', 'pop', 'r&b'],
    };

    final targetGenres = moodToGenres[mood.toLowerCase()] ?? ['pop'];

    final moodSongs = _songDatabase
        .where((song) => targetGenres.contains(song.genre.toLowerCase()))
        .toList();

    // Trier par pertinence (préparation pour scoring IA futur)
    moodSongs.sort((a, b) {
      final scoreA = a.playCount + (a.rating * 100);
      final scoreB = b.playCount + (b.rating * 100);
      return scoreB.compareTo(scoreA);
    });

    return moodSongs.take(maxResults).toList();
  }

  /// Obtenir les préférences utilisateur actuelles
  Map<String, dynamic> getUserPreferences() {
    final genreEntries = _genrePreferences.entries.toList();
    genreEntries.sort((a, b) => b.value.compareTo(a.value));
    final topGenres = genreEntries.take(5).map((e) => e.key).toList();

    final artistEntries = _artistPreferences.entries.toList();
    artistEntries.sort((a, b) => b.value.compareTo(a.value));
    final topArtists = artistEntries.take(5).map((e) => e.key).toList();

    return {
      'genrePreferences': Map<String, double>.from(_genrePreferences),
      'artistPreferences': Map<String, double>.from(_artistPreferences),
      'topGenres': topGenres,
      'topArtists': topArtists,
      'listeningHistorySize': _listeningHistory.length,
    };
  }

  /// Réinitialiser les préférences utilisateur
  void resetPreferences() {
    _genrePreferences.clear();
    _artistPreferences.clear();
    _listeningHistory.clear();
    _buildInitialPreferences();
    Logger.info(
      'Préférences utilisateur réinitialisées',
      'libservices\\recommendation_service_final',
    );
  }

  /// Préparation pour intégration IA future
  /// Cette méthode sera remplacée par un vrai modèle de machine learning
  Future<List<Song>> getAIRecommendations(
    Song currentAudio, {
    int maxResults = 10,
  }) async {
    // Placeholder pour l'intégration IA future
    Logger.info(
      'Recommandations IA (placeholder) - utiliser getRecommendations() pour le moment',
      'libservices\\recommendation_service_final',
    );

    // Simuler un délai de traitement IA
    await Future.delayed(const Duration(milliseconds: 500));

    // Pour l'instant, retourner les recommandations standards
    return getRecommendations(currentAudio, maxResults: maxResults);
  }

  /// Entraîner le modèle IA (placeholder pour future implémentation)
  Future<void> trainAIModel() async {
    Logger.info(
      'Entraînement du modèle IA (placeholder)',
      'libservices\\recommendation_service_final',
    );

    // Simuler un entraînement
    await Future.delayed(const Duration(seconds: 2));

    // Placeholder : logique d'entraînement future
    // - Analyser l'historique d'écoute
    // - Extraire des patterns
    // - Entraîner un modèle de recommandation
    // - Sauvegarder le modèle entraîné

    Logger.info(
      'Modèle IA entraîné avec succès (simulation)',
      'libservices\\recommendation_service_final',
    );
  }
}

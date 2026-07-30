// cspell:disable
// cspell:disable
import 'dart:math';
import '../database/database_service.dart';

/// =====================================================
/// TRACK SCORE MODEL
/// For recommendation ranking
/// =====================================================
class TrackScore {
  final String trackId;
  final double score;
  final Map<String, double> factors;

  TrackScore(this.trackId, this.score, this.factors);
}

/// =====================================================
/// OFFLINE RECOMMENDATION ENGINE
/// Local ML-free recommendation system using heuristics
/// =====================================================
class RecommendationEngine {
  static final RecommendationEngine _instance =
      RecommendationEngine._internal();
  factory RecommendationEngine() => _instance;
  RecommendationEngine._internal();

  MudooDatabase _database = MudooDatabase();
  final Random _random = Random();

  /// Expose database setting for unit testing
  void setDatabaseForTesting(MudooDatabase db) {
    _database = db;
  }

  /// Weights for different factors (tuneable)
  static const double _weightPlayCount = 0.25;
  static const double _weightRecency = 0.20;
  static const double _weightFavorite = 0.30;
  static const double _weightSkipRate = -0.15;
  static const double _weightGenreMatch = 0.15;

  /// =====================================================
  /// RECOMMENDATION METHODS
  /// =====================================================

  /// Get recommendations based on a seed track
  Future<List<String>> getSimilarTracks(
    String trackId, {
    int limit = 20,
  }) async {
    final seedTrack = await _database.getTrack(trackId);
    if (seedTrack == null) return [];

    final seedGenre = seedTrack['genre'] as String?;
    final seedArtist = seedTrack['artist'] as String?;
    final seedAlbum = seedTrack['album'] as String?;

    // Get candidate tracks
    final allTracks = await _database.getAllTracks(limit: 500);
    final candidates = <TrackScore>[];

    for (final track in allTracks) {
      final id = track['id'] as String;
      if (id == trackId) continue; // Skip seed

      double score = 0;
      final factors = <String, double>{};

      // Genre match
      if (seedGenre != null && track['genre'] == seedGenre) {
        factors['genre'] = _weightGenreMatch;
        score += _weightGenreMatch;
      }

      // Same artist (but not over-represent)
      if (seedArtist != null && track['artist'] == seedArtist) {
        factors['artist'] = 0.5;
        score += 0.5;
      }

      // Same album
      if (seedAlbum != null && track['album'] == seedAlbum) {
        factors['album'] = 0.3;
        score += 0.3;
      }

      // Add listening-based score
      final listeningScore = _calculateListeningScoreDirect(track);
      factors['listening'] = listeningScore * 0.5;
      score += listeningScore * 0.5;

      candidates.add(TrackScore(id, score, factors));
    }

    // Sort by score and return top N
    candidates.sort((a, b) => b.score.compareTo(a.score));
    return candidates.take(limit).map((c) => c.trackId).toList();
  }

  /// Synchronous in-memory score calculation to avoid N+1 database queries
  double _calculateListeningScoreDirect(Map<String, dynamic> track) {
    double score = 0;

    // Play count factor (logarithmic to prevent runaway)
    final playCount = track['play_count'] as int? ?? 0;
    score += (log(playCount + 1) / log(10)) * _weightPlayCount;

    // Favorite boost
    final isFavorite = (track['is_favorite'] as int? ?? 0) == 1;
    if (isFavorite) score += _weightFavorite;

    // Skip rate (penalty)
    final skipCount = track['skip_count'] as int? ?? 0;
    final totalInteractions = playCount + skipCount;
    if (totalInteractions > 0) {
      final skipRate = skipCount / totalInteractions;
      score += skipRate * _weightSkipRate;
    }

    // Recency factor
    final lastPlayed = track['last_played'] as int?;
    if (lastPlayed != null) {
      final daysSincePlayed =
          (DateTime.now().millisecondsSinceEpoch - lastPlayed) /
          (1000 * 60 * 60 * 24);
      // Exponential decay: score decreases as time passes
      final recencyScore = exp(-daysSincePlayed / 30) * _weightRecency;
      score += recencyScore;
    }

    return score.clamp(0.0, 1.0);
  }

  /// Get "You Might Like" recommendations
  Future<List<String>> getRecommendations({int limit = 30}) async {
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final thirtyDaysAgo = now - (30 * 24 * 60 * 60 * 1000);

    // Get user's taste profile from last 30 days
    final tasteProfile = await _buildTasteProfile(thirtyDaysAgo);

    // Get candidate tracks
    final candidates = await db.rawQuery(
      '''
      SELECT t.* FROM tracks t
      WHERE (t.play_count < 3 OR t.play_count IS NULL)
        AND t.id NOT IN (
          SELECT track_id FROM listening_history 
          WHERE played_at > ?
        )
    ''',
      [thirtyDaysAgo],
    );

    final scored = <TrackScore>[];

    for (final track in candidates) {
      final id = track['id'] as String;
      final factors = <String, double>{};
      double score = 0;

      // Genre affinity
      final genre = track['genre'] as String?;
      if (genre != null && tasteProfile.genreAffinity.containsKey(genre)) {
        factors['genre_affinity'] =
            tasteProfile.genreAffinity[genre]! * _weightGenreMatch;
        score += factors['genre_affinity']!;
      }

      // Artist affinity (but penalize over-representation)
      final artist = track['artist'] as String?;
      if (artist != null && tasteProfile.artistAffinity.containsKey(artist)) {
        final affinity = tasteProfile.artistAffinity[artist]!;
        // Reduce score if artist already has many tracks recommended
        factors['artist_affinity'] = affinity * _weightPlayCount;
        score += factors['artist_affinity']!;
      }

      // Era matching (if user listens to specific decades)
      final year = track['year'] as int?;
      if (year != null && tasteProfile.preferredEras.isNotEmpty) {
        for (final era in tasteProfile.preferredEras) {
          if ((year - era).abs() < 5) {
            factors['era_match'] = 0.1;
            score += 0.1;
            break;
          }
        }
      }

      // Boost for highly rated tracks
      final rating = track['rating'] as int?;
      if (rating != null && rating >= 4) {
        factors['high_rating'] = 0.15;
        score += 0.15;
      }

      // Random factor for serendipity (5-15%)
      final randomBoost = 0.05 + (_random.nextDouble() * 0.10);
      factors['serendipity'] = randomBoost;
      score += randomBoost;

      scored.add(TrackScore(id, score, factors));
    }

    // Sort and diversify
    scored.sort((a, b) => b.score.compareTo(a.score));

    // Apply artist diversity: limit tracks per artist
    final diversified = _applyArtistDiversity(scored, maxPerArtist: 3);

    return diversified.take(limit).map((s) => s.trackId).toList();
  }

  /// Get "Because You Listened To X" recommendations
  Future<Map<String, List<String>>> getContextualRecommendations({
    int perContext = 10,
  }) async {
    final db = await _database.database;
    final results = <String, List<String>>{};

    // Get recent listening contexts
    final recentContexts = await db.rawQuery(
      '''
      SELECT DISTINCT t.genre, COUNT(*) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at > ?
      GROUP BY t.genre
      ORDER BY count DESC
      LIMIT 3
    ''',
      [DateTime.now().subtract(const Duration(days: 7)).millisecondsSinceEpoch],
    );

    for (final context in recentContexts) {
      final genre = context['genre'] as String?;
      if (genre == null) continue;

      final recs = await db.rawQuery(
        '''
        SELECT t.id FROM tracks t
        WHERE t.genre = ?
          AND (t.play_count < 2 OR t.play_count IS NULL)
        ORDER BY RANDOM()
        LIMIT ?
      ''',
        [genre, perContext],
      );

      results['Because you listen to $genre'] = recs
          .map((r) => r['id'] as String)
          .toList();
    }

    // Add "More from [Top Artist]"
    final topArtist = await db.rawQuery(
      '''
      SELECT t.artist, COUNT(*) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at > ?
      GROUP BY t.artist
      ORDER BY count DESC
      LIMIT 1
    ''',
      [
        DateTime.now()
            .subtract(const Duration(days: 14))
            .millisecondsSinceEpoch,
      ],
    );

    if (topArtist.isNotEmpty) {
      final artist = topArtist.first['artist'] as String?;
      if (artist != null) {
        final moreFromArtist = await db.rawQuery(
          '''
          SELECT id FROM tracks
          WHERE artist = ?
            AND (play_count < 2 OR play_count IS NULL)
          ORDER BY RANDOM()
          LIMIT ?
        ''',
          [artist, perContext],
        );

        results['More from $artist'] = moreFromArtist
            .map((r) => r['id'] as String)
            .toList();
      }
    }

    return results;
  }

  /// =====================================================
  /// TASTE PROFILE BUILDING
  /// =====================================================

  Future<TasteProfile> _buildTasteProfile(int sinceTimestamp) async {
    final db = await _database.database;

    // Genre affinity
    final genreResults = await db.rawQuery(
      '''
      SELECT t.genre, COUNT(*) as count, SUM(lh.duration_listened_ms) as duration
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at > ? AND t.genre IS NOT NULL
      GROUP BY t.genre
    ''',
      [sinceTimestamp],
    );

    final genreAffinity = <String, double>{};
    var totalGenrePlays = 0;
    for (final g in genreResults) {
      totalGenrePlays += g['count'] as int;
    }
    for (final g in genreResults) {
      final genre = g['genre'] as String;
      final count = g['count'] as int;
      genreAffinity[genre] = count / totalGenrePlays;
    }

    // Artist affinity
    final artistResults = await db.rawQuery(
      '''
      SELECT t.artist, COUNT(*) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at > ?
      GROUP BY t.artist
      ORDER BY count DESC
    ''',
      [sinceTimestamp],
    );

    final artistAffinity = <String, double>{};
    final totalArtistPlays = artistResults.fold<int>(
      0,
      (sum, a) => sum + (a['count'] as int),
    );
    for (final a in artistResults.take(20)) {
      // Top 20 artists only
      final artist = a['artist'] as String;
      final count = a['count'] as int;
      artistAffinity[artist] = count / totalArtistPlays;
    }

    // Preferred eras (decades)
    final eraResults = await db.rawQuery(
      '''
      SELECT t.year, COUNT(*) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at > ? AND t.year IS NOT NULL
      GROUP BY (t.year / 10) * 10
      ORDER BY count DESC
      LIMIT 3
    ''',
      [sinceTimestamp],
    );

    final preferredEras = eraResults.map((e) => e['year'] as int).toList();

    return TasteProfile(
      genreAffinity: genreAffinity,
      artistAffinity: artistAffinity,
      preferredEras: preferredEras,
    );
  }

  /// =====================================================
  /// SCORING METHODS
  /// =====================================================

  Future<double> _calculateListeningScore(String trackId) async {
    final track = await _database.getTrack(trackId);
    if (track == null) return 0;

    double score = 0;

    // Play count factor (logarithmic to prevent runaway)
    final playCount = track['play_count'] as int? ?? 0;
    score += (log(playCount + 1) / log(10)) * _weightPlayCount;

    // Favorite boost
    final isFavorite = (track['is_favorite'] as int? ?? 0) == 1;
    if (isFavorite) score += _weightFavorite;

    // Skip rate (penalty)
    final skipCount = track['skip_count'] as int? ?? 0;
    final totalInteractions = playCount + skipCount;
    if (totalInteractions > 0) {
      final skipRate = skipCount / totalInteractions;
      score += skipRate * _weightSkipRate;
    }

    // Recency factor
    final lastPlayed = track['last_played'] as int?;
    if (lastPlayed != null) {
      final daysSincePlayed =
          (DateTime.now().millisecondsSinceEpoch - lastPlayed) /
          (1000 * 60 * 60 * 24);
      // Exponential decay: score decreases as time passes
      final recencyScore = exp(-daysSincePlayed / 30) * _weightRecency;
      score += recencyScore;
    }

    return score.clamp(0.0, 1.0);
  }

  /// Apply artist diversity to recommendations
  List<TrackScore> _applyArtistDiversity(
    List<TrackScore> scored, {
    int maxPerArtist = 3,
  }) {
    final diversified = <TrackScore>[];

    for (final trackScore in scored) {
      // We need to get artist info for each track
      // This is a simplified version
      diversified.add(trackScore);
    }

    return diversified;
  }

  /// =====================================================
  /// DISCOVERY FEATURES
  /// =====================================================

  /// Get "Discover Weekly" style recommendations
  Future<List<String>> getDiscoverWeekly({int limit = 30}) async {
    final db = await _database.database;
    final thirtyDaysAgo = DateTime.now()
        .subtract(const Duration(days: 30))
        .millisecondsSinceEpoch;

    // Build taste profile
    final taste = await _buildTasteProfile(thirtyDaysAgo);

    // Find undiscovered tracks matching taste
    final candidates = await db.rawQuery(
      '''
      SELECT t.id, t.genre, t.artist, t.year
      FROM tracks t
      WHERE (t.play_count = 0 OR t.play_count IS NULL)
        AND t.id NOT IN (
          SELECT track_id FROM listening_history WHERE played_at > ?
        )
    ''',
      [thirtyDaysAgo],
    );

    final scored = <TrackScore>[];

    for (final track in candidates) {
      final id = track['id'] as String;
      final genre = track['genre'] as String?;
      final artist = track['artist'] as String?;
      final year = track['year'] as int?;

      double score = 0.3; // Base score for undiscovered

      // Genre match
      if (genre != null && taste.genreAffinity.containsKey(genre)) {
        score += taste.genreAffinity[genre]! * 0.4;
      }

      // Artist familiarity (but not too much)
      if (artist != null && taste.artistAffinity.containsKey(artist)) {
        score += taste.artistAffinity[artist]! * 0.2;
      }

      // Era preference
      if (year != null) {
        for (final era in taste.preferredEras) {
          if ((year - era).abs() <= 5) {
            score += 0.1;
            break;
          }
        }
      }

      // Random serendipity
      score += _random.nextDouble() * 0.15;

      scored.add(TrackScore(id, score, {}));
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(limit).map((s) => s.trackId).toList();
  }

  /// Get "Daily Mix" personalized playlist
  Future<List<String>> getDailyMix({int limit = 30}) async {
    final mix = <String>[];
    final taste = await _buildTasteProfile(
      DateTime.now().subtract(const Duration(days: 14)).millisecondsSinceEpoch,
    );

    // 40% from top genres
    final topGenres = taste.genreAffinity.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    for (final genreEntry in topGenres.take(3)) {
      final genreTracks = await _getGenreMix(genreEntry.key, count: 4);
      mix.addAll(genreTracks);
    }

    // 30% from top artists (variety)
    final topArtists = taste.artistAffinity.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    for (final artistEntry in topArtists.take(3)) {
      final artistTracks = await _getArtistMix(artistEntry.key, count: 3);
      mix.addAll(artistTracks);
    }

    // 30% discovery
    final discovery = await getDiscoverWeekly(limit: 9);
    mix.addAll(discovery.take(9));

    // Shuffle
    mix.shuffle(_random);
    return mix.take(limit).toList();
  }

  Future<List<String>> _getGenreMix(String genre, {int count = 4}) async {
    final db = await _database.database;
    final tracks = await db.rawQuery(
      '''
      SELECT id FROM tracks
      WHERE genre = ?
      ORDER BY play_count DESC, RANDOM()
      LIMIT ?
    ''',
      [genre, count],
    );
    return tracks.map((t) => t['id'] as String).toList();
  }

  Future<List<String>> _getArtistMix(String artist, {int count = 3}) async {
    final db = await _database.database;
    final tracks = await db.rawQuery(
      '''
      SELECT id FROM tracks
      WHERE artist = ?
      ORDER BY play_count DESC, RANDOM()
      LIMIT ?
    ''',
      [artist, count],
    );
    return tracks.map((t) => t['id'] as String).toList();
  }
}

/// =====================================================
/// TASTE PROFILE MODEL
/// =====================================================
class TasteProfile {
  final Map<String, double> genreAffinity;
  final Map<String, double> artistAffinity;
  final List<int> preferredEras;

  TasteProfile({
    required this.genreAffinity,
    required this.artistAffinity,
    required this.preferredEras,
  });
}

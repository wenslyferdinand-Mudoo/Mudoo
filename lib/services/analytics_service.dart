import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/logger.dart';
import '../models/audio_model.dart';

/// ============================================
/// FIREBASE ANALYTICS SERVICE - MUDOO
/// ============================================
/// Suivi des statistiques d'écoute et engagement utilisateur:
/// - Événements de lecture audio
/// - Préférences musicales
/// - Engagement utilisateur
/// - Parcours dans l'app
///
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  FirebaseAnalytics? _analytics;
  bool _initialized = false;
  bool _enabled = false;

  /// ============================================
  /// INITIALIZATION
  /// ============================================

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool('s_analytics') ?? false;

      _analytics = FirebaseAnalytics.instance;

      // Configurer la collecte selon le consentement utilisateur (OFF par défaut)
      await _analytics!.setAnalyticsCollectionEnabled(_enabled);

      if (_enabled) {
        // Configurer les propriétés utilisateur par défaut uniquement si consenti
        await _setDefaultUserProperties();
      }

      _initialized = true;
      Logger.info('AnalyticsService initialized. Telemetry enabled: $_enabled');
    } catch (e) {
      Logger.error('Failed to initialize Analytics: $e');
    }
  }

  Future<void> _setDefaultUserProperties() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await _analytics!.setUserId(id: user.uid);
        await _analytics!.setUserProperty(
          name: 'authentication_status',
          value: 'authenticated',
        );
      } else {
        await _analytics!.setUserProperty(
          name: 'authentication_status',
          value: 'anonymous',
        );
      }
    } catch (e) {
      Logger.warning('Error setting default user properties: $e');
    }
  }

  /// ============================================
  /// AUDIO PLAYBACK EVENTS
  /// ============================================

  /// Enregistrer un événement de lecture de chanson
  Future<void> logSongPlayed(Song song, {String? source}) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'song_played',
        parameters: {
          'song_id': song.id,
          'song_title': _truncate(song.title, 100),
          'artist': _truncate(song.artist, 100),
          'album': _truncate(song.album, 100),
          'genre': song.genre,
          'duration_seconds': (song.duration / 1000).round(),
          'source':
              source ?? 'library', // library, search, playlist, recommendation
          'play_count': song.playCount,
          'is_favorite': song.isFavorite,
        },
      );

      Logger.info('Analytics: song_played - ${song.title}');
    } catch (e) {
      Logger.warning('Error logging song played: $e');
    }
  }

  /// Enregistrer un événement de pause
  Future<void> logSongPaused(Song song, int positionMs) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'song_paused',
        parameters: {
          'song_id': song.id,
          'position_seconds': (positionMs / 1000).round(),
          'progress_percent': _calculateProgress(positionMs, song.duration),
        },
      );
    } catch (e) {
      Logger.warning('Error logging song paused: $e');
    }
  }

  /// Enregistrer un événement de chanson terminée
  Future<void> logSongCompleted(Song song) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'song_completed',
        parameters: {
          'song_id': song.id,
          'song_title': _truncate(song.title, 100),
          'artist': _truncate(song.artist, 100),
          'duration_seconds': (song.duration / 1000).round(),
          'genre': song.genre,
        },
      );

      // Incrémenter le compteur de chansons complétées
      await _analytics!.logEvent(
        name: 'song_completion',
        parameters: {'completion_count': 1},
      );
    } catch (e) {
      Logger.warning('Error logging song completed: $e');
    }
  }

  /// Enregistrer un événement de passage à la chanson suivante
  Future<void> logSkipNext(Song fromSong, Song toSong) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'skip_next',
        parameters: {
          'from_song_id': fromSong.id,
          'to_song_id': toSong.id,
          'from_genre': fromSong.genre,
          'to_genre': toSong.genre,
        },
      );
    } catch (e) {
      Logger.warning('Error logging skip next: $e');
    }
  }

  /// Enregistrer un événement de retour à la chanson précédente
  Future<void> logSkipPrevious(Song fromSong, Song toSong) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'skip_previous',
        parameters: {'from_song_id': fromSong.id, 'to_song_id': toSong.id},
      );
    } catch (e) {
      Logger.warning('Error logging skip previous: $e');
    }
  }

  /// Enregistrer un changement de mode de lecture
  Future<void> logPlaybackModeChanged(String mode) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'playback_mode_changed',
        parameters: {
          'mode': mode, // normal, repeat_one, repeat_all, shuffle
        },
      );
    } catch (e) {
      Logger.warning('Error logging playback mode: $e');
    }
  }

  /// ============================================
  /// USER ENGAGEMENT EVENTS
  /// ============================================

  /// Enregistrer l'ouverture de l'application
  Future<void> logAppOpen() async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logAppOpen();
      Logger.info('Analytics: app_open');
    } catch (e) {
      Logger.warning('Error logging app open: $e');
    }
  }

  /// Enregistrer le temps de session
  Future<void> logSessionDuration(int durationSeconds) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'session_duration',
        parameters: {
          'duration_seconds': durationSeconds,
          'duration_minutes': (durationSeconds / 60).round(),
        },
      );
    } catch (e) {
      Logger.warning('Error logging session duration: $e');
    }
  }

  /// Enregistrer la navigation vers un écran
  Future<void> logScreenView(String screenName, {String? screenClass}) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logScreenView(
        screenName: screenName,
        screenClass: screenClass ?? screenName,
      );
    } catch (e) {
      Logger.warning('Error logging screen view: $e');
    }
  }

  /// Enregistrer une recherche
  Future<void> logSearch(String searchTerm, {int? resultCount}) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logSearch(searchTerm: searchTerm);

      // Événement personnalisé avec plus de détails
      await _analytics!.logEvent(
        name: 'music_search',
        parameters: {
          'search_term': _truncate(searchTerm, 100),
          'result_count': resultCount ?? 0,
          'has_results': (resultCount ?? 0) > 0,
        },
      );
    } catch (e) {
      Logger.warning('Error logging search: $e');
    }
  }

  /// ============================================
  /// FAVORITES & RATINGS
  /// ============================================

  /// Enregistrer l'ajout d'une chanson aux favoris
  Future<void> logAddToFavorites(Song song) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'add_to_favorites',
        parameters: {
          'song_id': song.id,
          'song_title': _truncate(song.title, 100),
          'artist': _truncate(song.artist, 100),
          'genre': song.genre,
        },
      );
    } catch (e) {
      Logger.warning('Error logging add to favorites: $e');
    }
  }

  /// Enregistrer la suppression d'une chanson des favoris
  Future<void> logRemoveFromFavorites(Song song) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'remove_from_favorites',
        parameters: {
          'song_id': song.id,
          'song_title': _truncate(song.title, 100),
        },
      );
    } catch (e) {
      Logger.warning('Error logging remove from favorites: $e');
    }
  }

  /// Enregistrer une notation
  Future<void> logSongRating(Song song, double rating) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'song_rated',
        parameters: {
          'song_id': song.id,
          'song_title': _truncate(song.title, 100),
          'rating': rating,
          'genre': song.genre,
        },
      );
    } catch (e) {
      Logger.warning('Error logging song rating: $e');
    }
  }

  /// ============================================
  /// PLAYLIST EVENTS
  /// ============================================

  /// Enregistrer la création d'une playlist
  Future<void> logPlaylistCreated(String playlistName, int songCount) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'playlist_created',
        parameters: {
          'playlist_name': _truncate(playlistName, 100),
          'song_count': songCount,
        },
      );
    } catch (e) {
      Logger.warning('Error logging playlist created: $e');
    }
  }

  /// Enregistrer l'ajout à une playlist
  Future<void> logAddToPlaylist(Song song, String playlistName) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'add_to_playlist',
        parameters: {
          'song_id': song.id,
          'song_title': _truncate(song.title, 100),
          'playlist_name': _truncate(playlistName, 100),
        },
      );
    } catch (e) {
      Logger.warning('Error logging add to playlist: $e');
    }
  }

  /// ============================================
  /// GENRE & PREFERENCE ANALYTICS
  /// ============================================

  /// Enregistrer les statistiques par genre
  Future<void> logGenreStats(String genre, int playCount) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'genre_engagement',
        parameters: {'genre': genre, 'play_count': playCount},
      );
    } catch (e) {
      Logger.warning('Error logging genre stats: $e');
    }
  }

  /// Enregistrer la modification des préférences utilisateur
  Future<void> logPreferencesChanged(Map<String, dynamic> preferences) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'preferences_changed',
        parameters: {
          'language': (preferences['language'] ?? 'unknown') as Object,
          'theme': (preferences['theme'] ?? 'unknown') as Object,
          'notifications': (preferences['notifications'] ?? false) as Object,
        },
      );
    } catch (e) {
      Logger.warning('Error logging preferences changed: $e');
    }
  }

  /// ============================================
  /// SHARING EVENTS
  /// ============================================

  /// Enregistrer un partage
  Future<void> logShare(Song song, String method) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logShare(
        contentType: 'song',
        itemId: song.id,
        method: method,
      );
    } catch (e) {
      Logger.warning('Error logging share: $e');
    }
  }

  /// ============================================
  /// USER PROPERTIES
  /// ============================================

  /// Définir une propriété utilisateur
  Future<void> setUserProperty(String name, String? value) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.setUserProperty(name: name, value: value);
    } catch (e) {
      Logger.warning('Error setting user property: $e');
    }
  }

  /// Définir l'ID utilisateur
  Future<void> setUserId(String? userId) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.setUserId(id: userId);
    } catch (e) {
      Logger.warning('Error setting user ID: $e');
    }
  }

  /// Mettre à jour les propriétés utilisateur basées sur les statistiques
  Future<void> updateUserPropertiesFromStats({
    required int totalSongs,
    required int totalListeningTime,
    required String favoriteGenre,
    required int playlistsCount,
  }) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.setUserProperty(
        name: 'total_songs',
        value: totalSongs.toString(),
      );
      await _analytics!.setUserProperty(
        name: 'total_listening_hours',
        value: (totalListeningTime / 3600000).toStringAsFixed(1),
      );
      await _analytics!.setUserProperty(
        name: 'favorite_genre',
        value: favoriteGenre,
      );
      await _analytics!.setUserProperty(
        name: 'playlists_count',
        value: playlistsCount.toString(),
      );
    } catch (e) {
      Logger.warning('Error updating user properties: $e');
    }
  }

  /// ============================================
  /// E-COMMERCE / PREMIUM FEATURES (pour futur)
  /// ============================================

  /// Enregistrer une tentative d'achat (pour futur premium)
  Future<void> logPurchaseIntent(String itemName, String itemId) async {
    if (!_initialized || !_enabled || _analytics == null) return;

    try {
      await _analytics!.logEvent(
        name: 'purchase_intent',
        parameters: {'item_name': itemName, 'item_id': itemId},
      );
    } catch (e) {
      Logger.warning('Error logging purchase intent: $e');
    }
  }

  /// ============================================
  /// CONFIGURATION
  /// ============================================

  /// Activer/désactiver Analytics
  Future<void> setAnalyticsCollectionEnabled(bool enabled) async {
    _enabled = enabled;
    if (_analytics != null) {
      await _analytics!.setAnalyticsCollectionEnabled(enabled);
      if (enabled) {
        await _setDefaultUserProperties();
      }
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('s_analytics', enabled);
    } catch (e) {
      Logger.warning('Failed to persist telemetry settings: $e');
    }
  }

  /// Réinitialiser Analytics (déconnexion)
  Future<void> resetAnalyticsData() async {
    if (_analytics != null) {
      await _analytics!.resetAnalyticsData();
    }
    await setUserId(null);
  }

  /// ============================================
  /// HELPERS
  /// ============================================

  String _truncate(String value, int maxLength) {
    if (value.length <= maxLength) return value;
    return '${value.substring(0, maxLength - 3)}...';
  }

  int _calculateProgress(int positionMs, int durationMs) {
    if (durationMs <= 0) return 0;
    return ((positionMs / durationMs) * 100).round();
  }

  /// Vérifier si Analytics est initialisé
  bool get isInitialized => _initialized;

  /// Vérifier si Analytics est activé
  bool get isEnabled => _enabled;
}

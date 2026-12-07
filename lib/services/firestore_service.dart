// cspell:disable
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import '../core/logger.dart';
import '../models/audio_model.dart';
import '../models/user_model.dart' as model;

/// ============================================
/// FIRESTORE SERVICE - MUDOO
/// ============================================
/// Gestion des données cloud pour Mudoo:
/// - Métadonnées musicales synchronisées
/// - Préférences utilisateur
/// - Playlists partagées
/// - Statistiques d'écoute cloud
///
class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  FirebaseFirestore? _firestore;
  bool _initialized = false;

  /// Collections Firestore
  static const String _usersCollection = 'users';
  static const String _songsCollection = 'songs';
  static const String _playlistsCollection = 'playlists';
  static const String _preferencesCollection = 'preferences';
  static const String _listeningStatsCollection = 'listening_stats';

  /// ============================================
  /// INITIALIZATION
  /// ============================================

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      _firestore = FirebaseFirestore.instance;

      // Activer la persistance offline (mode cache)
      _firestore?.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );

      _initialized = true;
      Logger.info('FirestoreService initialized successfully');
    } catch (e) {
      Logger.error('Failed to initialize Firestore: $e');
    }
  }

  /// ============================================
  /// USER DATA
  /// ============================================

  /// Sauvegarder les données utilisateur
  Future<void> saveUserData(model.User user) async {
    if (!_initialized || _firestore == null) return;

    try {
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        Logger.warning('Cannot save user data: no authenticated user');
        return;
      }

      // Bind the document and payload to the authenticated Firebase principal.
      // Entitlements (including isPremium) are server-authoritative and must
      // never be accepted from a client-controlled profile model.
      if (user.id != currentUser.uid) {
        Logger.warning('Cannot save user data: profile UID does not match authenticated user');
        return;
      }

      await _firestore!.collection(_usersCollection).doc(currentUser.uid).set({
        'uid': currentUser.uid,
        'email': user.email,
        'username': user.name,
        'avatar': user.avatar,
        'createdAt': Timestamp.fromDate(user.joinDate),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      Logger.info('User data saved to Firestore: ${user.id}');
    } catch (e) {
      Logger.error('Error saving user data: $e');
    }
  }

  /// Récupérer les données utilisateur
  Future<model.User?> getUserData(String uid) async {
    if (!_initialized || _firestore == null) return null;

    try {
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        Logger.warning('Cannot read user data: no authenticated user');
        return null;
      }

      // Never allow a caller-supplied UID to select another user's document.
      if (uid != currentUser.uid) {
        Logger.warning('Cannot read user data: requested UID does not match authenticated user');
        return null;
      }

      final doc = await _firestore!
          .collection(_usersCollection)
          .doc(currentUser.uid)
          .get();

      if (!doc.exists) return null;

      final data = doc.data()!;

      // Reject malformed or stale documents rather than reconstructing a
      // profile whose stored identity differs from the signed-in principal.
      if (data['uid'] != currentUser.uid) {
        Logger.warning('Cannot read user data: stored profile UID is inconsistent');
        return null;
      }

      return model.User(
        id: currentUser.uid,
        name: (data['username'] as String?) ?? '',
        email: (data['email'] as String?) ?? '',
        avatar: data['avatar'] as String?,
        joinDate: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        // A client-readable Firestore field is not proof of an entitlement.
        // Keep premium disabled until a trusted server entitlement flow exists.
        isPremium: false,
        stats: model.UserStats.empty,
        achievements: [],
      );
    } catch (e) {
      Logger.error('Error getting user data: $e');
      return null;
    }
  }

  /// ============================================
  /// MUSIC METADATA SYNC
  /// ============================================

  /// Synchroniser les métadonnées d'une chanson
  Future<void> syncSongMetadata(Song song) async {
    if (!_initialized || _firestore == null) return;

    try {
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      // Créer un ID unique basé sur le chemin du fichier
      final songId = _generateSongId(song.filePath);

      await _firestore!
          .collection(_usersCollection)
          .doc(currentUser.uid)
          .collection(_songsCollection)
          .doc(songId)
          .set({
            'id': songId,
            'title': song.title,
            'artist': song.artist,
            'album': song.album,
            'genre': song.genre,
            'duration': song.duration,
            'year': song.year,
            'trackNumber': song.trackNumber,
            'playCount': song.playCount,
            'isFavorite': song.isFavorite,
            'rating': song.rating,
            'lyrics': song.lyrics,
            'tags': song.tags,
            'lastPlayed': Timestamp.fromDate(song.lastPlayed),
            'syncedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      Logger.info('Song metadata synced: ${song.title}');
    } catch (e) {
      Logger.error('Error syncing song metadata: $e');
    }
  }

  /// Récupérer les métadonnées synchronisées
  Future<List<Map<String, dynamic>>> getSyncedSongs() async {
    if (!_initialized || _firestore == null) return [];

    try {
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) return [];

      final snapshot = await _firestore!
          .collection(_usersCollection)
          .doc(currentUser.uid)
          .collection(_songsCollection)
          .orderBy('lastPlayed', descending: true)
          .limit(100)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      Logger.error('Error getting synced songs: $e');
      return [];
    }
  }

  /// ============================================
  /// USER PREFERENCES
  /// ============================================

  /// Sauvegarder les préférences utilisateur
  Future<void> saveUserPreferences(Map<String, dynamic> preferences) async {
    if (!_initialized || _firestore == null) return;

    try {
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      await _firestore!
          .collection(_usersCollection)
          .doc(currentUser.uid)
          .collection(_preferencesCollection)
          .doc('settings')
          .set({
            ...preferences,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      Logger.info('User preferences saved');
    } catch (e) {
      Logger.error('Error saving preferences: $e');
    }
  }

  /// Récupérer les préférences utilisateur
  Future<Map<String, dynamic>?> getUserPreferences() async {
    if (!_initialized || _firestore == null) return null;

    try {
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) return null;

      final doc = await _firestore!
          .collection(_usersCollection)
          .doc(currentUser.uid)
          .collection(_preferencesCollection)
          .doc('settings')
          .get();

      if (!doc.exists) return null;

      return doc.data();
    } catch (e) {
      Logger.error('Error getting preferences: $e');
      return null;
    }
  }

  /// ============================================
  /// CLOUD PLAYLISTS
  /// ============================================

  /// Sauvegarder une playlist dans le cloud
  Future<void> savePlaylist({
    required String name,
    required List<String> songIds,
    String? description,
    bool isPublic = false,
  }) async {
    if (!_initialized || _firestore == null) return;

    try {
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      final playlistId = DateTime.now().millisecondsSinceEpoch.toString();

      await _firestore!.collection(_playlistsCollection).doc(playlistId).set({
        'id': playlistId,
        'name': name,
        'description': description,
        'ownerId': currentUser.uid,
        'songIds': songIds,
        'isPublic': isPublic,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Playlist saved to cloud: $name');
    } catch (e) {
      Logger.error('Error saving playlist: $e');
    }
  }

  /// Récupérer les playlists de l'utilisateur
  Future<List<Map<String, dynamic>>> getUserPlaylists() async {
    if (!_initialized || _firestore == null) return [];

    try {
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) return [];

      final snapshot = await _firestore!
          .collection(_playlistsCollection)
          .where('ownerId', isEqualTo: currentUser.uid)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      Logger.error('Error getting playlists: $e');
      return [];
    }
  }

  /// ============================================
  /// LISTENING STATS CLOUD
  /// ============================================

  /// Synchroniser les statistiques d'écoute
  Future<void> syncListeningStats({
    required String songId,
    required int playCount,
    required int totalListeningTime,
    required DateTime lastPlayed,
  }) async {
    if (!_initialized || _firestore == null) return;

    try {
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      final today = DateTime.now();
      final statsId =
          '${currentUser.uid}_${today.year}_${today.month}_${today.day}';

      await _firestore!.collection(_listeningStatsCollection).doc(statsId).set({
        'userId': currentUser.uid,
        'date': Timestamp.fromDate(today),
        'songId': songId,
        'playCount': playCount,
        'totalListeningTime': totalListeningTime,
        'lastPlayed': Timestamp.fromDate(lastPlayed),
        'syncedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      Logger.info('Listening stats synced for: $songId');
    } catch (e) {
      Logger.error('Error syncing listening stats: $e');
    }
  }

  /// Récupérer les statistiques globales
  Future<Map<String, dynamic>> getGlobalStats() async {
    if (!_initialized || _firestore == null) return {};

    try {
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) return {};

      // Agréger les statistiques sur les 30 derniers jours
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

      final snapshot = await _firestore!
          .collection(_listeningStatsCollection)
          .where('userId', isEqualTo: currentUser.uid)
          .where(
            'date',
            isGreaterThanOrEqualTo: Timestamp.fromDate(thirtyDaysAgo),
          )
          .get();

      int totalPlays = 0;
      int totalTime = 0;
      Set<String> uniqueSongs = {};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        totalPlays += (data['playCount'] as int? ?? 0);
        totalTime += (data['totalListeningTime'] as int? ?? 0);
        uniqueSongs.add(data['songId'] as String);
      }

      return {
        'totalPlays': totalPlays,
        'totalListeningTime': totalTime,
        'uniqueSongs': uniqueSongs.length,
        'period': '30_days',
      };
    } catch (e) {
      Logger.error('Error getting global stats: $e');
      return {};
    }
  }

  /// ============================================
  /// BATCH OPERATIONS
  /// ============================================

  /// Synchroniser plusieurs chansons en batch
  Future<void> batchSyncSongs(List<Song> songs) async {
    if (!_initialized || _firestore == null || songs.isEmpty) return;

    try {
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      final batch = _firestore!.batch();
      final collectionRef = _firestore!
          .collection(_usersCollection)
          .doc(currentUser.uid)
          .collection(_songsCollection);

      for (final song in songs.take(500)) {
        // Limite Firestore batch
        final songId = _generateSongId(song.filePath);
        final docRef = collectionRef.doc(songId);

        batch.set(docRef, {
          'id': songId,
          'title': song.title,
          'artist': song.artist,
          'album': song.album,
          'genre': song.genre,
          'duration': song.duration,
          'playCount': song.playCount,
          'isFavorite': song.isFavorite,
          'rating': song.rating,
          'lastPlayed': Timestamp.fromDate(song.lastPlayed),
          'syncedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      await batch.commit();
      Logger.info('Batch sync completed: ${songs.length} songs');
    } catch (e) {
      Logger.error('Error batch syncing songs: $e');
    }
  }

  /// ============================================
  /// REALTIME LISTENERS
  /// ============================================

  /// Écouter les changements de préférences en temps réel
  Stream<Map<String, dynamic>?> listenToPreferences() {
    if (!_initialized || _firestore == null) {
      return Stream.value(null);
    }

    final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return Stream.value(null);
    }

    return _firestore!
        .collection(_usersCollection)
        .doc(currentUser.uid)
        .collection(_preferencesCollection)
        .doc('settings')
        .snapshots()
        .map((snapshot) => snapshot.data());
  }

  /// ============================================
  /// HELPERS
  /// ============================================

  String _generateSongId(String filePath) {
    // Créer un hash unique du chemin du fichier
    return filePath.hashCode.toRadixString(16).padLeft(16, '0');
  }

  /// Vérifier si Firestore est disponible
  bool get isInitialized => _initialized;

  /// Vérifier si l'utilisateur est authentifié
  bool get isUserAuthenticated =>
      firebase_auth.FirebaseAuth.instance.currentUser != null;
}

import 'dart:async';
import 'package:on_audio_query/on_audio_query.dart';
import '../models/audio_track.dart';
import '../services/metadata_service.dart';
import '../core/permissions/permissions_manager.dart';
import '../core/errors/exceptions.dart';

/// ============================================
/// MEDIA LIBRARY SERVICE - Local Music Scanner
/// ============================================
/// Service haut niveau pour gérer la bibliothèque musicale
/// Utilise on_audio_query pour le scan système

class MediaLibraryService {
  static final MediaLibraryService _instance = MediaLibraryService._internal();
  factory MediaLibraryService() => _instance;
  MediaLibraryService._internal();

  final OnAudioQuery _audioQuery = OnAudioQuery();
  final MetadataService _metadataService = MetadataService();
  final PermissionsManager _permissions = PermissionsManager();

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  // Stream pour les changements de la bibliothèque
  final _libraryUpdateController = StreamController<void>.broadcast();
  Stream<void> get libraryUpdates => _libraryUpdateController.stream;

  /// Initialiser le service
  Future<void> initialize() async {
    if (_isInitialized) return;

    // Vérifier/demander les permissions
    final hasPermission = await _permissions.requestAllPermissions();
    if (!hasPermission) {
      throw PermissionException(
        'Les permissions de stockage sont requises pour accéder à la musique',
        code: 'PERMISSION_DENIED',
      );
    }

    _isInitialized = true;
  }

  // ==========================================
  // SCAN MÉDIA SYSTÈME
  // ==========================================

  /// Obtenir toutes les chansons du système
  Future<List<AudioTrack>> getAllSongs() async {
    _checkInitialized();

    try {
      final songs = await _audioQuery.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );

      return songs.map((song) => _convertSongModel(song)).toList();
    } catch (e) {
      throw MediaScanException(
        'Erreur lors du scan des chansons: $e',
        code: 'SCAN_SONGS_ERROR',
        originalError: e,
      );
    }
  }

  /// Obtenir tous les albums
  Future<List<AlbumModel>> getAllAlbums() async {
    _checkInitialized();
    return await _audioQuery.queryAlbums();
  }

  /// Obtenir tous les artistes
  Future<List<ArtistModel>> getAllArtists() async {
    _checkInitialized();
    return await _audioQuery.queryArtists();
  }

  /// Obtenir toutes les playlists
  Future<List<PlaylistModel>> getAllPlaylists() async {
    _checkInitialized();
    return await _audioQuery.queryPlaylists();
  }

  /// Obtenir les genres
  Future<List<GenreModel>> getAllGenres() async {
    _checkInitialized();
    return await _audioQuery.queryGenres();
  }

  /// Obtenir les chansons d'un album
  Future<List<AudioTrack>> getSongsFromAlbum(int albumId) async {
    _checkInitialized();

    try {
      final songs = await _audioQuery.queryAudiosFrom(
        AudiosFromType.ALBUM_ID,
        albumId,
      );
      return songs.map((song) => _convertSongModel(song)).toList();
    } catch (e) {
      throw MediaScanException(
        'Erreur lors de la récupération des chansons de l\'album: $e',
        code: 'ALBUM_SONGS_ERROR',
        originalError: e,
      );
    }
  }

  /// Obtenir les chansons d'un artiste
  Future<List<AudioTrack>> getSongsFromArtist(int artistId) async {
    _checkInitialized();

    try {
      final songs = await _audioQuery.queryAudiosFrom(
        AudiosFromType.ARTIST_ID,
        artistId,
      );
      return songs.map((song) => _convertSongModel(song)).toList();
    } catch (e) {
      throw MediaScanException(
        'Erreur lors de la récupération des chansons de l\'artiste: $e',
        code: 'ARTIST_SONGS_ERROR',
        originalError: e,
      );
    }
  }

  // ==========================================
  // RECHERCHE
  // ==========================================

  /// Rechercher des chansons
  Future<List<AudioTrack>> searchSongs(String query) async {
    _checkInitialized();

    if (query.isEmpty) return [];

    try {
      final allSongs = await getAllSongs();
      final lowerQuery = query.toLowerCase();

      return allSongs.where((song) {
        return song.title.toLowerCase().contains(lowerQuery) ||
            song.artist.toLowerCase().contains(lowerQuery) ||
            song.album.toLowerCase().contains(lowerQuery);
      }).toList();
    } catch (e) {
      throw MediaScanException(
        'Erreur lors de la recherche: $e',
        code: 'SEARCH_ERROR',
        originalError: e,
      );
    }
  }

  // ==========================================
  // ARTWORK
  // ==========================================

  /// Obtenir l'artwork d'une chanson
  Future<List<int>?> getArtwork(int songId, {int size = 300}) async {
    _checkInitialized();

    try {
      return await _audioQuery.queryArtwork(
        songId,
        ArtworkType.AUDIO,
        format: ArtworkFormat.JPEG,
        size: size,
        quality: 100,
      );
    } catch (e) {
      return null;
    }
  }

  /// Obtenir l'artwork d'un album
  Future<List<int>?> getAlbumArtwork(int albumId, {int size = 500}) async {
    _checkInitialized();

    try {
      return await _audioQuery.queryArtwork(
        albumId,
        ArtworkType.ALBUM,
        format: ArtworkFormat.JPEG,
        size: size,
        quality: 100,
      );
    } catch (e) {
      return null;
    }
  }

  // ==========================================
  // UTILITAIRES
  // ==========================================

  void _checkInitialized() {
    if (!_isInitialized) {
      throw StateError(
        'MediaLibraryService not initialized. Call initialize() first.',
      );
    }
  }

  AudioTrack _convertSongModel(SongModel song) {
    return AudioTrack(
      id: song.id.toString(),
      path: song.data,
      title: song.title,
      artist: song.artist ?? 'Unknown Artist',
      album: song.album ?? 'Unknown Album',
      albumArtist: null,
      durationMs: song.duration ?? 0,
      trackNumber: song.track,
      year: null,
      genre: song.genre,
      fileSize: song.size ?? 0,
      lastModified: DateTime.fromMillisecondsSinceEpoch(song.dateModified ?? 0),
    );
  }

  /// Rafraîchir la bibliothèque
  Future<void> refreshLibrary() async {
    _libraryUpdateController.add(null);
  }

  /// Libérer les ressources
  void dispose() {
    _libraryUpdateController.close();
    _metadataService.dispose();
  }
}

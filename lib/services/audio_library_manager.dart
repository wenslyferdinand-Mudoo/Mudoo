import 'dart:async';

import '../models/audio_track.dart';
import '../models/audio_model.dart';
import 'audio_service.dart';
import 'music_scanner_service.dart';

/// Classe d'intégration entre MusicScannerService et AudioService
/// 
/// Permet de scanner la bibliothèque musicale et de charger les pistes dans le lecteur
class AudioLibraryManager {
  static final AudioLibraryManager _instance = AudioLibraryManager._internal();
  factory AudioLibraryManager() => _instance;
  AudioLibraryManager._internal();

  final _scannerService = MusicScannerService();
  final _audioService = AudioService();

  /// Stream de progression du scan
  Stream<ScanProgress> get scanProgress => _scannerService.progressStream;

  /// Liste des pistes scannées
  List<AudioTrack> _library = [];
  List<AudioTrack> get library => List.unmodifiable(_library);

  /// État du scan
  bool get isScanning => _scannerService.isScanning;

  /// Charge la bibliothèque musicale depuis les répertoires par défaut
  /// 
  /// [useIsolate] : Utiliser Isolate pour les gros dossiers
  Future<List<AudioTrack>> loadDefaultLibrary({bool useIsolate = true}) async {
    final tracks = await _scannerService.scanDefaultMusicDirectories();
    _library = tracks;
    
    // Convertir les AudioTrack en Song pour le player
    final songs = tracks.map((track) => _convertToSong(track)).toList();
    
    if (songs.isNotEmpty) {
      // Charger la file d'attente dans AudioService
      _audioService.clearQueue();
      _audioService.addToQueue(songs);
    }
    
    return tracks;
  }

  /// Charge un répertoire spécifique
  /// 
  /// [directoryPath] : Chemin du répertoire à scanner
  /// [useIsolate] : Utiliser Isolate pour les gros dossiers
  Future<List<AudioTrack>> loadDirectory(
    String directoryPath, {
    bool useIsolate = true,
  }) async {
    final tracks = await _scannerService.scanDirectory(directoryPath, useIsolate: useIsolate);
    _library = tracks;
    
    // Convertir et charger dans le player
    final songs = tracks.map((track) => _convertToSong(track)).toList();
    if (songs.isNotEmpty) {
      _audioService.clearQueue();
      _audioService.addToQueue(songs);
    }
    
    return tracks;
  }

  /// Joue une piste AudioTrack
  /// 
  /// [track] : La piste à jouer
  /// [queue] : File d'attente optionnelle (par défaut utilise toute la bibliothèque)
  Future<void> playTrack(AudioTrack track, {List<AudioTrack>? queue}) async {
    final songsToPlay = queue ?? _library;
    final songs = songsToPlay.map((t) => _convertToSong(t)).toList();
    final song = _convertToSong(track);
    final startIndex = songsToPlay.indexOf(track);
    
    await _audioService.playSong(song, queue: songs, startIndex: startIndex >= 0 ? startIndex : 0);
  }

  /// Convertit un AudioTrack en Song pour le AudioService
  Song _convertToSong(AudioTrack track) {
    return Song(
      id: track.id,
      title: track.displayTitle,
      artist: track.artist,
      album: track.album,
      albumArt: track.albumArtPath ?? '',
      duration: track.durationMs,
      filePath: track.path,
      genre: track.genre ?? 'Unknown',
      year: track.year ?? 0,
      isFavorite: false,
      addedDate: track.lastModified ?? DateTime.now(),
      lastPlayed: DateTime.now(),
      tags: track.genre != null ? [track.genre!] : [],
    );
  }

  /// Recherche dans la bibliothèque
  List<AudioTrack> searchLibrary(String query) {
    final lowerQuery = query.toLowerCase();
    return _library.where((track) {
      return track.title.toLowerCase().contains(lowerQuery) ||
             track.artist.toLowerCase().contains(lowerQuery) ||
             track.album.toLowerCase().contains(lowerQuery) ||
             (track.genre?.toLowerCase().contains(lowerQuery) ?? false);
    }).toList();
  }

  /// Filtre par genre
  List<AudioTrack> filterByGenre(String genre) {
    return _library.where((track) => 
      track.genre?.toLowerCase() == genre.toLowerCase()
    ).toList();
  }

  /// Filtre par artiste
  List<AudioTrack> filterByArtist(String artist) {
    return _library.where((track) => 
      track.artist.toLowerCase() == artist.toLowerCase()
    ).toList();
  }

  /// Filtre par album
  List<AudioTrack> filterByAlbum(String album) {
    return _library.where((track) => 
      track.album.toLowerCase() == album.toLowerCase()
    ).toList();
  }

  /// Annule le scan en cours
  void cancelScan() {
    _scannerService.cancelScan();
  }

  /// Libère les ressources
  void dispose() {
    _scannerService.dispose();
  }
}

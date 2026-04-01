import 'dart:async';

import '../models/audio_track.dart';
import '../models/audio_model.dart';
import 'audio_service.dart';
import 'music_scanner_service.dart';

/// =======================================================
/// AUDIO LIBRARY MANAGER
/// Bridge Scanner ↔ AudioService
/// Mudoo Production Architecture
/// =======================================================
class AudioLibraryManager {
  /// ---------------- SINGLETON ----------------
  static final AudioLibraryManager _instance = AudioLibraryManager._internal();

  factory AudioLibraryManager() => _instance;

  AudioLibraryManager._internal();

  /// ---------------- SERVICES ----------------
  final MusicScannerService _scannerService = MusicScannerService();
  final AudioService _audioService = AudioService.instance;

  /// ---------------- STATE ----------------
  List<AudioTrack> _library = [];

  /// Cache conversion AudioTrack → Song
  final Map<String, Song> _songCache = {};

  bool _disposed = false;

  /// ---------------- GETTERS ----------------
  Stream<ScanProgress> get scanProgress => _scannerService.progressStream;

  List<AudioTrack> get library => List.unmodifiable(_library);

  bool get isScanning => _scannerService.isScanning;

  /// =======================================================
  /// LOAD DEFAULT LIBRARY
  /// =======================================================
  Future<List<AudioTrack>> loadDefaultLibrary({bool useIsolate = true}) async {
    _ensureNotDisposed();

    final tracks = await _scannerService.scanDefaultMusicDirectories(
      useIsolate: useIsolate,
    );

    _updateLibrary(tracks);

    return _library;
  }

  /// =======================================================
  /// LOAD CUSTOM DIRECTORY
  /// =======================================================
  Future<List<AudioTrack>> loadDirectory(
    String directoryPath, {
    bool useIsolate = true,
  }) async {
    _ensureNotDisposed();

    final tracks = await _scannerService.scanDirectory(
      directoryPath,
      useIsolate: useIsolate,
    );

    _updateLibrary(tracks);

    return _library;
  }

  /// =======================================================
  /// UPDATE LIBRARY + QUEUE
  /// =======================================================
  void _updateLibrary(List<AudioTrack> tracks) {
    _library = tracks;

    _songCache.clear();

    final songs = tracks.map(_convertToSong).toList();

    if (songs.isNotEmpty) {
      _audioService
        ..clearQueue()
        ..addToQueue(songs);
    }
  }

  /// =======================================================
  /// PLAY TRACK
  /// =======================================================
  Future<void> playTrack(AudioTrack track, {List<AudioTrack>? queue}) async {
    _ensureNotDisposed();

    final source = queue ?? _library;

    final songs = source.map(_convertToSong).toList();

    final index = source.indexWhere((t) => t.id == track.id);

    await _audioService.playSong(
      _convertToSong(track),
      queue: songs,
      startIndex: index < 0 ? 0 : index,
    );
  }

  /// =======================================================
  /// CONVERSION + CACHE
  /// =======================================================
  Song _convertToSong(AudioTrack track) {
    /// Cache hit
    if (_songCache.containsKey(track.id)) {
      return _songCache[track.id]!;
    }

    final song = Song(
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

    _songCache[track.id] = song;

    return song;
  }

  /// =======================================================
  /// SEARCH
  /// =======================================================
  List<AudioTrack> searchLibrary(String query) {
    final q = query.toLowerCase();

    return _library.where((track) {
      return track.title.toLowerCase().contains(q) ||
          track.artist.toLowerCase().contains(q) ||
          track.album.toLowerCase().contains(q) ||
          (track.genre ?? '').toLowerCase().contains(q);
    }).toList();
  }

  /// =======================================================
  /// FILTERS
  /// =======================================================
  List<AudioTrack> filterByGenre(String genre) => _library
      .where((t) => (t.genre ?? '').toLowerCase() == genre.toLowerCase())
      .toList();

  List<AudioTrack> filterByArtist(String artist) => _library
      .where((t) => t.artist.toLowerCase() == artist.toLowerCase())
      .toList();

  List<AudioTrack> filterByAlbum(String album) => _library
      .where((t) => t.album.toLowerCase() == album.toLowerCase())
      .toList();

  /// =======================================================
  /// SCAN CONTROL
  /// =======================================================
  void cancelScan() => _scannerService.cancelScan();

  /// =======================================================
  /// SAFETY
  /// =======================================================
  void _ensureNotDisposed() {
    if (_disposed) {
      throw StateError('AudioLibraryManager already disposed');
    }
  }

  /// =======================================================
  /// DISPOSE
  /// =======================================================
  void dispose() {
    if (_disposed) return;

    _scannerService.dispose();
    _songCache.clear();
    _disposed = true;
  }
}

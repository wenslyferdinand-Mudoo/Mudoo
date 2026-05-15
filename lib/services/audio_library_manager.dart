import 'dart:async';
import 'dart:io';

import '../models/audio_track.dart';
import '../models/track_entity.dart';
import 'unified_audio_service.dart';
import 'music_scanner_service.dart';

/// =======================================================
/// AUDIO LIBRARY MANAGER
/// Bridge Scanner ↔ UnifiedAudioService
/// Mudoo Production Architecture
/// =======================================================
class AudioLibraryManager {
  /// ---------------- SINGLETON ----------------
  static final AudioLibraryManager _instance = AudioLibraryManager._internal();

  factory AudioLibraryManager() => _instance;

  AudioLibraryManager._internal();

  /// ---------------- SERVICES ----------------
  final MusicScannerService _scannerService = MusicScannerService();

  /// ---------------- STATE ----------------
  List<AudioTrack> _library = [];

  /// Cache conversion AudioTrack → TrackEntity
  final Map<String, TrackEntity> _entityCache = {};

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

    final tracks = await _scannerService.scanAllAudio(useIsolate: useIsolate);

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
    _entityCache.clear();
  }

  /// =======================================================
  /// PLAY TRACK
  /// =======================================================
  Future<void> playTrack(AudioTrack track, {List<AudioTrack>? queue}) async {
    _ensureNotDisposed();

    final source = queue ?? _library;
    final entities = source.map(_convertToEntity).toList();
    final index = source.indexWhere((t) => t.id == track.id);

    await UnifiedAudioService.instance.playTrack(
      _convertToEntity(track),
      queue: entities,
      startIndex: index < 0 ? 0 : index,
    );
  }

  /// =======================================================
  /// CONVERSION + CACHE
  /// =======================================================
  /// Convert AudioTrack to TrackEntity (public API)
  TrackEntity convertToEntity(AudioTrack track) => _convertToEntity(track);

  TrackEntity _convertToEntity(AudioTrack track) {
    if (_entityCache.containsKey(track.id)) {
      return _entityCache[track.id]!;
    }

    final entity = TrackEntity(
      id: track.id,
      path: track.path,
      title: track.displayTitle,
      artist: track.artist,
      album: track.album,
      duration: Duration(milliseconds: track.durationMs),
      year: track.year,
      genre: track.genre,
      coverUrl: track.albumArtPath,
      bitrate: track.bitrate,
      sampleRate: track.sampleRate,
      fileSize: track.fileSize,
      lastModified: track.lastModified,
      hasEmbeddedArt: track.hasEmbeddedArt,
    );

    _entityCache[track.id] = entity;
    return entity;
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
  /// TRACK MANAGEMENT
  /// =======================================================

  /// Hard-delete a track from library and optionally from storage.
  /// Returns true if successfully deleted from disk.
  Future<bool> deleteTrack(String trackId, {bool deleteFromDisk = true}) async {
    _ensureNotDisposed();

    final index = _library.indexWhere((t) => t.id == trackId);
    if (index < 0) return false;

    final track = _library[index];
    bool fileDeleted = false;

    // Delete from disk if requested
    if (deleteFromDisk) {
      try {
        final file = File(track.path);
        if (await file.exists()) {
          await file.delete();
          fileDeleted = true;
        }
      } catch (e) {
        // File deletion failed, but continue to remove from library
        fileDeleted = false;
      }
    }

    // Remove from library list
    _library.removeAt(index);

    // Remove from entity cache
    _entityCache.remove(trackId);

    // If currently playing, stop playback
    final currentTrack = UnifiedAudioService.instance.currentTrack.value;
    if (currentTrack?.id == trackId) {
      await UnifiedAudioService.instance.stop();
    }

    return fileDeleted;
  }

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
    _entityCache.clear();
    _disposed = true;
  }
}

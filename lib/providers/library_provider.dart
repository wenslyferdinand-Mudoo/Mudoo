import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/media_library_service.dart';
import '../services/music_scanner_service.dart';
import '../models/audio_track.dart';
import '../core/logger.dart';

// ============================================================
// LIBRARY STATE
// ============================================================

class LibraryState {
  final List<AudioTrack> tracks;
  final bool isScanning;
  final int scannedCount;
  final int totalCount;
  final String? scanMessage;
  final String? error;

  const LibraryState({
    this.tracks = const [],
    this.isScanning = false,
    this.scannedCount = 0,
    this.totalCount = 0,
    this.scanMessage,
    this.error,
  });

  bool get isEmpty => tracks.isEmpty;
  int get trackCount => tracks.length;

  LibraryState copyWith({
    List<AudioTrack>? tracks,
    bool? isScanning,
    int? scannedCount,
    int? totalCount,
    String? scanMessage,
    String? error,
    bool clearError = false,
  }) {
    return LibraryState(
      tracks: tracks ?? this.tracks,
      isScanning: isScanning ?? this.isScanning,
      scannedCount: scannedCount ?? this.scannedCount,
      totalCount: totalCount ?? this.totalCount,
      scanMessage: scanMessage ?? this.scanMessage,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

// ============================================================
// LIBRARY NOTIFIER
// ============================================================

class LibraryNotifier extends StateNotifier<LibraryState> {
  final MediaLibraryService _library = MediaLibraryService();
  StreamSubscription<ScanProgress>? _progressSub;

  LibraryNotifier() : super(const LibraryState()) {
    _progressSub = _library.scanProgress.listen(_onScanProgress);
  }

  void _onScanProgress(ScanProgress p) {
    state = state.copyWith(
      isScanning: true,
      scannedCount: p.processed,
      totalCount: p.total,
      scanMessage: p.message,
    );
  }

  Future<void> loadLibrary() async {
    if (state.isScanning) return;
    try {
      state = state.copyWith(isScanning: true, scanMessage: 'Chargement...', clearError: true);
      final tracks = await _library.getAllSongs();
      state = state.copyWith(
        tracks: tracks.toList(),
        isScanning: false,
        scanMessage: null,
        clearError: true,
      );
    } catch (e) {
      Logger.error('LibraryNotifier.loadLibrary: $e');
      state = state.copyWith(isScanning: false, error: e.toString());
    }
  }

  Future<void> scanMusic() async {
    if (state.isScanning) return;
    try {
      state = state.copyWith(isScanning: true, scanMessage: 'Scan en cours...', clearError: true);
      final tracks = await _library.getAllSongs(forceRefresh: true);
      state = state.copyWith(
        tracks: tracks.toList(),
        isScanning: false,
        scanMessage: null,
        clearError: true,
      );
    } catch (e) {
      Logger.error('LibraryNotifier.scanMusic: $e');
      state = state.copyWith(isScanning: false, error: e.toString());
    }
  }

  List<AudioTrack> searchTracks(String query) {
    if (query.isEmpty) return state.tracks;
    final q = query.toLowerCase();
    return state.tracks.where((t) =>
      t.displayTitle.toLowerCase().contains(q) ||
      t.artist.toLowerCase().contains(q) ||
      t.album.toLowerCase().contains(q)
    ).toList();
  }

  List<AudioTrack> getByGenre(String genre) {
    return state.tracks
        .where((t) => (t.genre ?? '').toLowerCase() == genre.toLowerCase())
        .toList();
  }

  List<String> get allGenres {
    return state.tracks
        .map((t) => t.genre)
        .where((g) => g != null && g.isNotEmpty)
        .cast<String>()
        .toSet()
        .toList()
      ..sort();
  }

  Map<String, List<AudioTrack>> get byArtist {
    final map = <String, List<AudioTrack>>{};
    for (final t in state.tracks) {
      map.putIfAbsent(t.artist, () => []).add(t);
    }
    return map;
  }

  Map<String, List<AudioTrack>> get byAlbum {
    final map = <String, List<AudioTrack>>{};
    for (final t in state.tracks) {
      map.putIfAbsent(t.album, () => []).add(t);
    }
    return map;
  }

  @override
  void dispose() {
    _progressSub?.cancel();
    super.dispose();
  }
}

// ============================================================
// PROVIDERS
// ============================================================

final libraryProvider = StateNotifierProvider<LibraryNotifier, LibraryState>(
  (ref) => LibraryNotifier(),
);

final libraryTracksProvider = Provider<List<AudioTrack>>((ref) {
  return ref.watch(libraryProvider).tracks;
});

final libraryGenresProvider = Provider<List<String>>((ref) {
  return ref.read(libraryProvider.notifier).allGenres;
});

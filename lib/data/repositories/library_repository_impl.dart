// cspell:disable
import '../../domain/repositories_interfaces/i_library_repository.dart';
import '../../models/audio_track.dart';
import '../../services/media_library_service.dart';

/// ============================================================
/// LIBRARY REPOSITORY IMPL — wraps MediaLibraryService
/// ============================================================
class LibraryRepositoryImpl implements ILibraryRepository {
  LibraryRepositoryImpl();

  MediaLibraryService get _svc => MediaLibraryService();

  // ── Scan & Load ───────────────────────────────────────────
  @override
  Future<List<AudioTrack>> getAllTracks({bool forceRefresh = false}) =>
      _svc.getAllSongs(forceRefresh: forceRefresh);

  @override
  Future<int> scanLibrary() async {
    final tracks = await _svc.getAllSongs(forceRefresh: true);
    return tracks.length;
  }

  @override
  Stream<void> get libraryUpdates => _svc.libraryUpdates;

  @override
  bool get isScanning => _svc.isScanning;

  // ── Search ────────────────────────────────────────────────
  @override
  Future<List<AudioTrack>> searchTracks(String query) =>
      _svc.searchSongs(query);

  // ── Single Track ──────────────────────────────────────────
  @override
  Future<AudioTrack?> getTrackById(String id) async {
    final all = await getAllTracks();
    try {
      return all.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  // ── Aggregations ──────────────────────────────────────────
  @override
  Future<List<Map<String, dynamic>>> getAllAlbums() => _svc.getAllAlbums();

  @override
  Future<List<Map<String, dynamic>>> getAllArtists() => _svc.getAllArtists();

  @override
  Future<List<Map<String, dynamic>>> getAllGenres() => _svc.getAllGenres();

  @override
  Future<List<AudioTrack>> getTracksByAlbum(String albumName) =>
      _svc.getSongsFromAlbum(albumName);

  @override
  Future<List<AudioTrack>> getTracksByArtist(String artistName) =>
      _svc.getSongsFromArtist(artistName);

  // ── Refresh ───────────────────────────────────────────────
  @override
  Future<void> refreshLibrary() => _svc.refreshLibrary();
}

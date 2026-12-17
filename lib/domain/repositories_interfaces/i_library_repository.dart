// cspell:disable
import '../../models/audio_track.dart';

/// ============================================================
/// I LIBRARY REPOSITORY — Music library data contract
/// Implementations: data/repositories/library_repository_impl.dart
/// ============================================================
abstract class ILibraryRepository {
  // ── Scan & Load ───────────────────────────────────────────
  /// Load all audio tracks from device storage.
  Future<List<AudioTrack>> getAllTracks({bool forceRefresh = false});

  /// Trigger a full library scan and return found track count.
  Future<int> scanLibrary();

  /// Stream of scan progress events.
  Stream<void> get libraryUpdates;

  /// True while a scan is in progress.
  bool get isScanning;

  // ── Search ────────────────────────────────────────────────
  Future<List<AudioTrack>> searchTracks(String query);

  // ── Single Track ──────────────────────────────────────────
  Future<AudioTrack?> getTrackById(String id);

  // ── Aggregations ──────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getAllAlbums();
  Future<List<Map<String, dynamic>>> getAllArtists();
  Future<List<Map<String, dynamic>>> getAllGenres();
  Future<List<AudioTrack>> getTracksByAlbum(String albumName);
  Future<List<AudioTrack>> getTracksByArtist(String artistName);

  // ── Refresh ───────────────────────────────────────────────
  Future<void> refreshLibrary();
}

import '../../../core/database/database_service.dart';
import '../../../models/audio_track.dart';

/// Repository for managing track persistence and retrieval.
/// Single source of truth for all track-related data in Mudoo.
class TrackRepository {
  final MudooDatabase _db;

  TrackRepository({MudooDatabase? db}) : _db = db ?? MudooDatabase();

  // ── Read ──────────────────────────────────────────────────

  Future<AudioTrack?> getById(String id) async {
    final map = await _db.getTrack(id);
    if (map == null) return null;
    return AudioTrack.fromMap(map);
  }

  Future<AudioTrack?> getByPath(String path) async {
    final map = await _db.getTrackByPath(path);
    if (map == null) return null;
    return AudioTrack.fromMap(map);
  }

  Future<List<AudioTrack>> getAll({
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    final results = await _db.getAllTracks(
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
    return results.map(AudioTrack.fromMap).toList();
  }

  // ── Search ────────────────────────────────────────────────

  Future<List<AudioTrack>> search(String query) async {
    final results = await _db.searchTracks(query);
    return results.map(AudioTrack.fromMap).toList();
  }

  // ── Smart Queries ─────────────────────────────────────────

  Future<List<AudioTrack>> getMostPlayed({int limit = 50}) async {
    final results = await _db.getMostPlayedTracks(limit: limit);
    return results.map(AudioTrack.fromMap).toList();
  }

  Future<List<AudioTrack>> getRecentlyPlayed({int limit = 50}) async {
    final results = await _db.getRecentlyPlayedTracks(limit: limit);
    return results.map(AudioTrack.fromMap).toList();
  }

  Future<List<AudioTrack>> getRecentlyAdded({int limit = 50}) async {
    final results = await _db.getRecentlyAddedTracks(limit: limit);
    return results.map(AudioTrack.fromMap).toList();
  }

  Future<List<AudioTrack>> getFavorites({int limit = 100}) async {
    final results = await _db.getFavoriteTracks(limit: limit);
    return results.map(AudioTrack.fromMap).toList();
  }

  // ── Write ─────────────────────────────────────────────────

  Future<int> insert(AudioTrack track) async {
    return await _db.insertTrack(track.toMap());
  }

  Future<void> insertBatch(List<AudioTrack> tracks) async {
    await _db.insertTracksBatch(tracks.map((t) => t.toMap()).toList());
  }

  Future<int> update(AudioTrack track) async {
    return await _db.updateTrack(track.id, track.toMap());
  }

  // ── Delete ────────────────────────────────────────────────

  Future<int> delete(String id) async {
    return await _db.deleteTrack(id);
  }

  // ── Stats ─────────────────────────────────────────────────

  Future<int> count() => _db.getTrackCount();

  Future<int> totalDuration() => _db.getTotalDuration();

  // ── Duplicates ────────────────────────────────────────────

  Future<bool> isDuplicate(String fileHash) async {
    final db = await _db.database;
    final results = await db.query(
      'tracks',
      where: 'file_hash = ?',
      whereArgs: [fileHash],
      limit: 1,
    );
    return results.isNotEmpty;
  }

  Future<List<AudioTrack>> getDuplicates() async {
    final results = await _db.getDuplicateTracks();
    return results.map(AudioTrack.fromMap).toList();
  }
}

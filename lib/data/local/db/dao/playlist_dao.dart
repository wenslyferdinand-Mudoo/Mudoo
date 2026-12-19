// cspell:disable
import 'package:sqflite/sqflite.dart';
import '../../../../core/database/database_service.dart';
import '../../../../models/playlist_model.dart';
import '../../../../models/audio_track.dart';
import '../../../../core/logger.dart';

/// ============================================================
/// PLAYLIST DAO — Data Access Object for playlists
/// Uses MudooDatabase for SQLite persistence.
///
/// Column names follow the real `playlists` / `playlist_tracks`
/// schema in core/database/database_schema.dart; Playlist.toMap()
/// already emits the correct keys (type, cover_art_path,
/// date_created, date_modified).
/// ============================================================
class PlaylistDao {
  static const String _table = 'playlists';
  static const String _pivotTable = 'playlist_tracks';

  final MudooDatabase _db = MudooDatabase.instance;

  // ── Insert / Upsert ───────────────────────────────────────

  /// SQLite errors are logged, then rethrown so callers can observe them.
  Future<void> upsertPlaylist(Playlist playlist) async {
    try {
      // Non-destructive upsert; date_created is preserved on updates.
      await _db.upsertPlaylist(playlist.toMap());
    } catch (e) {
      Logger.error('PlaylistDao.upsertPlaylist error: $e');
      rethrow;
    }
  }

  // ── Queries ───────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getAllRaw() async {
    try {
      final db = await _db.database;
      return await db.query(_table, orderBy: 'date_modified DESC');
    } catch (e) {
      Logger.error('PlaylistDao.getAllRaw error: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getRawById(String id) async {
    try {
      final db = await _db.database;
      final rows = await db.query(_table, where: 'id = ?', whereArgs: [id]);
      return rows.isEmpty ? null : rows.first;
    } catch (e) {
      Logger.error('PlaylistDao.getRawById error: $e');
      rethrow;
    }
  }

  // ── Delete ────────────────────────────────────────────────

  Future<void> deleteById(String id) async {
    try {
      final db = await _db.database;
      await db.transaction((txn) async {
        await txn.delete(_table, where: 'id = ?', whereArgs: [id]);
        await txn.delete(_pivotTable, where: 'playlist_id = ?', whereArgs: [id]);
      });
    } catch (e) {
      Logger.error('PlaylistDao.deleteById error: $e');
      rethrow;
    }
  }

  // ── Pivot (playlist ↔ tracks) ─────────────────────────────

  Future<void> addTrackLink(
    String playlistId,
    AudioTrack track,
    int position,
  ) async {
    try {
      final db = await _db.database;
      await db.insert(_pivotTable, {
        'playlist_id': playlistId,
        'track_id': track.id,
        'position': position,
        'date_added': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      Logger.error('PlaylistDao.addTrackLink error: $e');
      rethrow;
    }
  }

  Future<void> removeTrackLink(String playlistId, String trackId) async {
    try {
      final db = await _db.database;
      await db.delete(
        _pivotTable,
        where: 'playlist_id = ? AND track_id = ?',
        whereArgs: [playlistId, trackId],
      );
    } catch (e) {
      Logger.error('PlaylistDao.removeTrackLink error: $e');
      rethrow;
    }
  }
}

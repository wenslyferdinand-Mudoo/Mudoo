// cspell:disable
import 'package:sqflite/sqflite.dart';
import '../../../../core/database/database_service.dart';
import '../../../../models/playlist_model.dart';
import '../../../../models/audio_track.dart';
import '../../../../core/logger.dart';

/// ============================================================
/// PLAYLIST DAO — Data Access Object for playlists
/// Uses MudooDatabase for SQLite persistence.
/// ============================================================
class PlaylistDao {
  static const String _table = 'playlists';
  static const String _pivotTable = 'playlist_tracks';

  final MudooDatabase _db = MudooDatabase();

  // ── Insert / Upsert ───────────────────────────────────────

  Future<void> upsertPlaylist(Playlist playlist) async {
    try {
      final db = await _db.database;
      final row = _toRow(playlist);
      await db.transaction((txn) async {
        final existing = await txn.query(
          _table,
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [playlist.id],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          await txn.update(
            _table,
            row,
            where: 'id = ?',
            whereArgs: [playlist.id],
          );
        } else {
          await txn.insert(
            _table,
            row,
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        }
      });
    } catch (e) {
      Logger.error('PlaylistDao.upsertPlaylist error: $e');
    }
  }

  // ── Queries ───────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getAllRaw() async {
    try {
      final db = await _db.database;
      return await db.query(_table, orderBy: 'date_created DESC');
    } catch (e) {
      Logger.error('PlaylistDao.getAllRaw error: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getRawById(String id) async {
    try {
      final db = await _db.database;
      final rows = await db.query(_table, where: 'id = ?', whereArgs: [id]);
      return rows.isEmpty ? null : rows.first;
    } catch (e) {
      Logger.error('PlaylistDao.getRawById error: $e');
      return null;
    }
  }

  // ── Delete ────────────────────────────────────────────────

  Future<void> deleteById(String id) async {
    try {
      final db = await _db.database;
      await db.delete(_table, where: 'id = ?', whereArgs: [id]);
      await db.delete(_pivotTable, where: 'playlist_id = ?', whereArgs: [id]);
    } catch (e) {
      Logger.error('PlaylistDao.deleteById error: $e');
    }
  }

  // ── Pivot (playlist ↔ tracks) ─────────────────────────────

  Future<void> addTrackLink(String playlistId, AudioTrack track, int position) async {
    try {
      final db = await _db.database;
      await db.transaction((txn) async {
        final existing = await txn.query(
          _pivotTable,
          columns: ['id'],
          where: 'playlist_id = ? AND track_id = ?',
          whereArgs: [playlistId, track.id],
          limit: 1,
        );
        if (existing.isEmpty) {
          await txn.insert(
            _pivotTable,
            {
              'playlist_id': playlistId,
              'track_id': track.id,
              'position': position,
              'date_added': DateTime.now().millisecondsSinceEpoch,
            },
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        }
      });
    } catch (e) {
      Logger.error('PlaylistDao.addTrackLink error: $e');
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
    }
  }

  // ── Serialization ─────────────────────────────────────────

  Map<String, dynamic> _toRow(Playlist p) => p.toMap();
}

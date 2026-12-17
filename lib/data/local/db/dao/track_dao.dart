// cspell:disable
import 'package:sqflite/sqflite.dart';
import '../../../../core/database/database_service.dart';
import '../../../../models/audio_track.dart';
import '../../../../core/logger.dart';

/// ============================================================
/// TRACK DAO — Data Access Object for audio tracks
/// Uses MudooDatabase (core/database/database_service.dart)
/// ============================================================
class TrackDao {
  static const String _table = 'tracks';

  final MudooDatabase _db = MudooDatabase();

  // ── Insert / Upsert ───────────────────────────────────────

  Future<void> insertTrack(AudioTrack track) async {
    try {
      final db = await _db.database;
      await db.insert(
        _table,
        _toRow(track),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      Logger.error('TrackDao.insertTrack error: $e');
    }
  }

  Future<void> insertAll(List<AudioTrack> tracks) async {
    try {
      final db = await _db.database;
      final batch = db.batch();
      for (final t in tracks) {
        batch.insert(_table, _toRow(t), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    } catch (e) {
      Logger.error('TrackDao.insertAll error: $e');
    }
  }

  // ── Queries ───────────────────────────────────────────────

  Future<List<AudioTrack>> getAll() async {
    try {
      final db = await _db.database;
      final rows = await db.query(_table, orderBy: 'title ASC');
      return rows.map(_fromRow).toList();
    } catch (e) {
      Logger.error('TrackDao.getAll error: $e');
      return [];
    }
  }

  Future<AudioTrack?> getById(String id) async {
    try {
      final db = await _db.database;
      final rows = await db.query(_table, where: 'id = ?', whereArgs: [id]);
      if (rows.isEmpty) return null;
      return _fromRow(rows.first);
    } catch (e) {
      Logger.error('TrackDao.getById error: $e');
      return null;
    }
  }

  Future<List<AudioTrack>> search(String query) async {
    try {
      final db = await _db.database;
      final like = '%${query.toLowerCase()}%';
      final rows = await db.query(
        _table,
        where: 'LOWER(title) LIKE ? OR LOWER(artist) LIKE ? OR LOWER(album) LIKE ?',
        whereArgs: [like, like, like],
        orderBy: 'title ASC',
      );
      return rows.map(_fromRow).toList();
    } catch (e) {
      Logger.error('TrackDao.search error: $e');
      return [];
    }
  }

  Future<int> count() async {
    try {
      final db = await _db.database;
      final result = await db.rawQuery('SELECT COUNT(*) as cnt FROM $_table');
      return (result.first['cnt'] as int?) ?? 0;
    } catch (e) {
      Logger.error('TrackDao.count error: $e');
      return 0;
    }
  }

  // ── Delete ────────────────────────────────────────────────

  Future<void> deleteById(String id) async {
    try {
      final db = await _db.database;
      await db.delete(_table, where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      Logger.error('TrackDao.deleteById error: $e');
    }
  }

  Future<void> deleteAll() async {
    try {
      final db = await _db.database;
      await db.delete(_table);
    } catch (e) {
      Logger.error('TrackDao.deleteAll error: $e');
    }
  }

  // ── Serialization ─────────────────────────────────────────

  Map<String, dynamic> _toRow(AudioTrack t) => {
    'id': t.id,
    'path': t.path,
    'title': t.title,
    'artist': t.artist,
    'album': t.album,
    'duration_ms': t.durationMs,
    'genre': t.genre,
    'album_art_path': t.albumArtPath,
    'last_modified': t.lastModified?.millisecondsSinceEpoch,
  };

  AudioTrack _fromRow(Map<String, dynamic> row) => AudioTrack(
    id: row['id'] as String,
    path: row['path'] as String,
    title: row['title'] as String? ?? 'Unknown',
    artist: row['artist'] as String? ?? 'Unknown',
    album: row['album'] as String? ?? 'Unknown',
    durationMs: (row['duration_ms'] as int?) ?? 0,
    genre: row['genre'] as String?,
    albumArtPath: row['album_art_path'] as String?,
    lastModified: row['last_modified'] != null
        ? DateTime.fromMillisecondsSinceEpoch(row['last_modified'] as int)
        : null,
  );
}

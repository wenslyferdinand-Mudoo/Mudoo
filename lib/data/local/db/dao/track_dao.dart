// cspell:disable
import '../../../../core/database/database_service.dart';
import '../../../../models/audio_track.dart';
import '../../../../core/logger.dart';
import '../../../../services/file_availability_service.dart';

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
      await _db.insertTrack(_toRow(track));
    } catch (e) {
      Logger.error('TrackDao.insertTrack error: $e');
    }
  }

  Future<void> insertAll(List<AudioTrack> tracks) async {
    try {
      // Route each item through the non-destructive canonical upsert.
      // Do not use batch.insert(REPLACE): it can delete parent rows and
      // cascade into playlist links, lyrics, and listening history.
      for (final track in tracks) {
        await _db.insertTrack(_toRow(track));
      }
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
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return [];
    try {
      final db = await _db.database;
      final escape = String.fromCharCode(92);
      final escaped = normalized
          .replaceAll(escape, '$escape$escape')
          .replaceAll('%', '$escape%')
          .replaceAll('_', '${escape}_');
      final like = '%$escaped%';
      final rows = await db.rawQuery(
        r"SELECT * FROM tracks "
        r"WHERE LOWER(title) LIKE ? ESCAPE char(92) "
        r"OR LOWER(artist) LIKE ? ESCAPE char(92) "
        r"OR LOWER(album) LIKE ? ESCAPE char(92) ORDER BY title ASC",
        [like, like, like],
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

  // ── File availability (LOT G — non-destructive) ───────────
  // Updates only `file_availability`. Never deletes rows, never
  // touches relations, counters or the stored path.

  Future<void> setAvailability(String trackId, FileAvailability status) async {
    try {
      final db = await _db.database;
      await db.update(
        _table,
        {'file_availability': status.value},
        where: 'id = ?',
        whereArgs: [trackId],
      );
    } catch (e) {
      Logger.error('TrackDao.setAvailability error: $e');
    }
  }

  Future<FileAvailability> getAvailability(String trackId) async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        _table,
        columns: ['file_availability'],
        where: 'id = ?',
        whereArgs: [trackId],
      );
      if (rows.isEmpty) return FileAvailability.unknown;
      return FileAvailability.fromDbValue(
        rows.first['file_availability'] as String?,
      );
    } catch (e) {
      Logger.error('TrackDao.getAvailability error: $e');
      return FileAvailability.unknown;
    }
  }

  /// Deletes all tracks (only used by tests and explicit user wipe).
  Future<void> deleteAll() async {
    try {
      final db = await _db.database;
      await db.delete(_table);
    } catch (e) {
      Logger.error('TrackDao.deleteAll error: $e');
    }
  }

  // ── Serialization ─────────────────────────────────────────

  Map<String, dynamic> _toRow(AudioTrack t) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return {
      'id': t.id,
      'path': t.path,
      'title': t.title,
      'artist': t.artist,
      'album': t.album,
      'album_artist': t.albumArtist,
      'duration_ms': t.durationMs,
      'track_number': t.trackNumber,
      'year': t.year,
      'genre': t.genre,
      'composer': t.composer,
      'bitrate': t.bitrate,
      'sample_rate': t.sampleRate,
      'file_size': t.fileSize,
      // AudioTrack does not currently expose a content digest. Empty means
      // "unknown"; duplicate detection must ignore this sentinel.
      'file_hash': '',
      'cover_art_path': t.albumArtPath,
      'has_embedded_art': t.hasEmbeddedArt ? 1 : 0,
      'language': t.language,
      'language_confidence': t.languageConfidence,
      'date_added': now,
      'date_modified': t.lastModified?.millisecondsSinceEpoch ?? now,
    };
  }

  AudioTrack _fromRow(Map<String, dynamic> row) => rowToTrack(row);

  /// Conversion ligne SQLite (snake_case) → AudioTrack.
  /// Public pour les repositories qui joignent `tracks` directement
  /// (ex. playlist_tracks) — AudioTrack.fromMap attend du camelCase.
  static AudioTrack rowToTrack(Map<String, dynamic> row) => AudioTrack(
    id: row['id'] as String,
    path: row['path'] as String,
    title: row['title'] as String? ?? 'Unknown',
    artist: row['artist'] as String? ?? 'Unknown',
    album: row['album'] as String? ?? 'Unknown',
    albumArtist: row['album_artist'] as String?,
    durationMs: (row['duration_ms'] as int?) ?? 0,
    trackNumber: row['track_number'] as int?,
    year: row['year'] as int?,
    genre: row['genre'] as String?,
    composer: row['composer'] as String?,
    bitrate: row['bitrate'] as int?,
    sampleRate: row['sample_rate'] as int?,
    fileSize: row['file_size'] as int?,
    albumArtPath: row['cover_art_path'] as String?,
    language: row['language'] as String?,
    languageConfidence: (row['language_confidence'] as num?)?.toDouble(),
    hasEmbeddedArt: (row['has_embedded_art'] as int? ?? 0) == 1,
    lastModified: row['date_modified'] != null
        ? DateTime.fromMillisecondsSinceEpoch(row['date_modified'] as int)
        : null,
    fileAvailability: row['file_availability'] as String?,
  );
}

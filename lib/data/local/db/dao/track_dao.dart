// cspell:disable
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../../../core/database/database_service.dart';
import '../../../../models/audio_track.dart';
import '../../../../core/logger.dart';

/// ============================================================
/// TRACK DAO — Data Access Object for audio tracks
/// Uses MudooDatabase (core/database/database_service.dart)
///
/// Column names and NOT NULL fields follow the real `tracks`
/// schema in core/database/database_schema.dart. file_hash uses
/// the same rule as MediaScannerService._computeFileHash: MD5 of
/// file bytes, else MD5 of "path:size:mtime".
/// ============================================================
class TrackDao {
  static const String _table = 'tracks';

  final MudooDatabase _db = MudooDatabase.instance;

  // ── Insert / Upsert ───────────────────────────────────────

  /// SQLite errors are logged, then rethrown so callers can observe them.
  Future<void> insertTrack(AudioTrack track) async {
    try {
      // Non-destructive upsert: REPLACE cascades to playlist_tracks,
      // listening_history and lyrics. date_added is preserved on updates.
      await _db.upsertTrack(await _toRow(track));
    } catch (e) {
      Logger.error('TrackDao.insertTrack error: $e');
      rethrow;
    }
  }

  Future<void> insertAll(List<AudioTrack> tracks) async {
    try {
      final rows = <Map<String, dynamic>>[
        for (final track in tracks) await _toRow(track),
      ];
      await _db.insertTracksBatch(rows);
    } catch (e) {
      Logger.error('TrackDao.insertAll error: $e');
      rethrow;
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
      rethrow;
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
      rethrow;
    }
  }

  Future<List<AudioTrack>> search(String query) async {
    try {
      final db = await _db.database;
      final like = '%${query.toLowerCase()}%';
      final rows = await db.query(
        _table,
        where:
            'LOWER(title) LIKE ? OR LOWER(artist) LIKE ? OR LOWER(album) LIKE ?',
        whereArgs: [like, like, like],
        orderBy: 'title ASC',
      );
      return rows.map(_fromRow).toList();
    } catch (e) {
      Logger.error('TrackDao.search error: $e');
      rethrow;
    }
  }

  Future<int> count() async {
    try {
      final db = await _db.database;
      final result = await db.rawQuery('SELECT COUNT(*) as cnt FROM $_table');
      return (result.first['cnt'] as int?) ?? 0;
    } catch (e) {
      Logger.error('TrackDao.count error: $e');
      rethrow;
    }
  }

  // ── Delete ────────────────────────────────────────────────

  Future<void> deleteById(String id) async {
    try {
      final db = await _db.database;
      await db.delete(_table, where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      Logger.error('TrackDao.deleteById error: $e');
      rethrow;
    }
  }

  Future<void> deleteAll() async {
    try {
      final db = await _db.database;
      await db.delete(_table);
    } catch (e) {
      Logger.error('TrackDao.deleteAll error: $e');
      rethrow;
    }
  }

  // ── Serialization ─────────────────────────────────────────

  Future<Map<String, dynamic>> _toRow(AudioTrack t) async {
    final stat = await _statFile(t.path);
    final now = DateTime.now().millisecondsSinceEpoch;
    return {
      'id': t.id,
      'path': t.path,
      'title': t.title,
      'artist': t.artist,
      'album': t.album,
      'album_artist': t.albumArtist,
      'genre': t.genre,
      'composer': t.composer,
      'year': t.year,
      'track_number': t.trackNumber,
      'duration_ms': t.durationMs,
      'bitrate': t.bitrate,
      'sample_rate': t.sampleRate,
      'file_size': t.fileSize ?? stat?.size,
      'file_hash': await _fileHashFor(t, stat),
      'format': _fileExtension(t.path),
      'cover_art_path': t.albumArtPath,
      'has_embedded_art': t.hasEmbeddedArt ? 1 : 0,
      'date_added': now,
      'date_modified': t.lastModified?.millisecondsSinceEpoch ??
          stat?.modified.millisecondsSinceEpoch ??
          now,
    };
  }

  Future<FileStat?> _statFile(String path) async {
    try {
      return await File(path).stat();
    } catch (_) {
      return null;
    }
  }

  String? _fileExtension(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return null;
    return path.substring(dot + 1).toLowerCase();
  }

  /// MD5 of the file content computed over the read stream, so memory stays
  /// bounded by the chunk size. Digest is identical to `md5.convert(bytes)`.
  /// Throws if the file is missing, unreadable or the stream is interrupted.
  static Future<String> md5OfFile(File file) async =>
      (await md5.bind(file.openRead()).first).toString();

  /// Same file_hash rule as MediaScannerService._computeFileHash: MD5 of the
  /// file bytes, else MD5 of "path:size:mtime" when the file is unreadable.
  Future<String> _fileHashFor(AudioTrack t, FileStat? stat) async {
    try {
      return await md5OfFile(File(t.path));
    } catch (_) {
      final size = t.fileSize ?? stat?.size ?? 0;
      final modified = t.lastModified?.millisecondsSinceEpoch ??
          stat?.modified.millisecondsSinceEpoch ??
          0;
      return md5.convert(utf8.encode('${t.path}:$size:$modified')).toString();
    }
  }

  AudioTrack _fromRow(Map<String, dynamic> row) => AudioTrack(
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
    hasEmbeddedArt: (row['has_embedded_art'] as int?) == 1,
    lastModified: row['date_modified'] != null
        ? DateTime.fromMillisecondsSinceEpoch(row['date_modified'] as int)
        : null,
  );
}

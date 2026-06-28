import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_service.dart';
import '../../../models/playlist_model.dart';
import '../../../models/audio_track.dart';

/// Repository for handling all Playlist persistence via MudooDatabase (SQLite).
class PlaylistRepository {
  final MudooDatabase _db;

  PlaylistRepository({MudooDatabase? db}) : _db = db ?? MudooDatabase();

  // ─── Playlists CRUD ───────────────────────────────────────

  Future<List<Playlist>> getAll() async {
    final db = await _db.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'playlists',
      orderBy: 'date_modified DESC',
    );

    final List<Playlist> playlists = [];
    for (final map in maps) {
      final tracks = await getTracks(map['id'] as String);
      playlists.add(Playlist.fromMap({...map, 'tracks': tracks.map((t) => t.toMap()).toList()}));
    }
    return playlists;
  }

  Future<Playlist?> getById(String id) async {
    final db = await _db.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'playlists',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return null;

    final tracks = await getTracks(id);
    return Playlist.fromMap({...maps.first, 'tracks': tracks.map((t) => t.toMap()).toList()});
  }

  Future<void> insert(Playlist playlist) async {
    final db = await _db.database;
    await db.insert(
      'playlists',
      playlist.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> update(Playlist playlist) async {
    final db = await _db.database;
    await db.update(
      'playlists',
      playlist.toMap(),
      where: 'id = ?',
      whereArgs: [playlist.id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.delete('playlist_tracks', where: 'playlist_id = ?', whereArgs: [id]);
      await txn.delete('playlists', where: 'id = ?', whereArgs: [id]);
    });
  }

  // ─── Playlist Tracks ──────────────────────────────────────

  Future<List<AudioTrack>> getTracks(String playlistId) async {
    final db = await _db.database;
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT t.*, pt.position
      FROM tracks t
      JOIN playlist_tracks pt ON t.id = pt.track_id
      WHERE pt.playlist_id = ?
      ORDER BY pt.position ASC
    ''', [playlistId]);

    return maps.map((m) => AudioTrack.fromMap(m)).toList();
  }

  Future<void> addTrack(String playlistId, String trackId, int position) async {
    final db = await _db.database;
    await db.insert('playlist_tracks', {
      'playlist_id': playlistId,
      'track_id': trackId,
      'position': position,
      'date_added': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);

    await _updatePlaylistStats(playlistId);
  }

  Future<void> removeTrack(String playlistId, String trackId) async {
    final db = await _db.database;
    await db.delete(
      'playlist_tracks',
      where: 'playlist_id = ? AND track_id = ?',
      whereArgs: [playlistId, trackId],
    );

    await _updatePlaylistStats(playlistId);
  }

  Future<void> clearTracks(String playlistId) async {
    final db = await _db.database;
    await db.delete(
      'playlist_tracks',
      where: 'playlist_id = ?',
      whereArgs: [playlistId],
    );
  }

  Future<void> reorderTracks(String playlistId, List<String> trackIds) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      for (int i = 0; i < trackIds.length; i++) {
        await txn.update(
          'playlist_tracks',
          {'position': i},
          where: 'playlist_id = ? AND track_id = ?',
          whereArgs: [playlistId, trackIds[i]],
        );
      }
    });
    await _updatePlaylistStats(playlistId);
  }

  Future<void> _updatePlaylistStats(String playlistId) async {
    final db = await _db.database;
    await db.rawQuery('''
      UPDATE playlists
      SET track_count = (SELECT COUNT(*) FROM playlist_tracks WHERE playlist_id = ?),
          duration_ms = (SELECT IFNULL(SUM(t.duration_ms), 0) FROM playlist_tracks pt
                         JOIN tracks t ON pt.track_id = t.id
                         WHERE pt.playlist_id = ?),
          date_modified = ?
      WHERE id = ?
    ''', [
      playlistId,
      playlistId,
      DateTime.now().millisecondsSinceEpoch,
      playlistId,
    ]);
  }

  // ─── Search ───────────────────────────────────────────────

  Future<List<Playlist>> search(String query) async {
    final results = await _db.searchPlaylists(query);

    final List<Playlist> playlists = [];
    for (final map in results) {
      final tracks = await getTracks(map['id'] as String);
      playlists.add(Playlist.fromMap({
        ...map,
        'tracks': tracks.map((t) => t.toMap()).toList(),
      }));
    }
    return playlists;
  }
}

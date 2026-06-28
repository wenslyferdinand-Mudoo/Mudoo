import '../../../core/database/database_service.dart';

class LocalShareRepository {
  final MudooDatabase _db;

  LocalShareRepository({MudooDatabase? db}) : _db = db ?? MudooDatabase();

  Future<Map<String, dynamic>?> getPlaylistById(String id) async {
    final db = await _db.database;
    final results = await db.query(
      'playlists',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<List<Map<String, dynamic>>> getPlaylistTracks(String playlistId) async {
    return await _db.getPlaylistTracks(playlistId);
  }

  Future<int> insertPlaylist(Map<String, dynamic> data) async {
    final db = await _db.database;
    return await db.insert('playlists', data);
  }

  Future<int> insertPlaylistTrack(Map<String, dynamic> data) async {
    final db = await _db.database;
    return await db.insert('playlist_tracks', data);
  }

  Future<List<Map<String, dynamic>>> findMatchingTrack(String title, String artist) async {
    final db = await _db.database;
    return await db.query(
      'tracks',
      where: 'title = ? AND artist = ?',
      whereArgs: [title, artist],
      limit: 1,
    );
  }
}

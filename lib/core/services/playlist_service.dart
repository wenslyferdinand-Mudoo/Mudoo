import 'dart:async';
import 'dart:convert';
import '../../models/playlist_model.dart';
import '../../models/audio_track.dart';
import '../database/database_service.dart';
import '../logger.dart';

/// Smart playlist types for auto-generated playlists
enum SmartPlaylistType {
  manual,
  favorites,
  recentlyPlayed,
  recentlyAdded,
  mostPlayed,
  neverPlayed,
  discoverWeekly,
  dailyMix,
}

/// Service CRUD pour les playlists utilisateur Mudoo.
/// Centralized in MudooDatabase.
class PlaylistService {
  static final PlaylistService _instance = PlaylistService._internal();
  factory PlaylistService() => _instance;
  PlaylistService._internal();

  final MudooDatabase _database = MudooDatabase();
  final _updateController = StreamController<String>.broadcast();

  /// Stream of playlist update events
  Stream<String> get updateStream => _updateController.stream;

  // ─── Read ─────────────────────────────────────────────────

  Future<List<Playlist>> loadAll() async {
    try {
      final db = await _database.database;
      final results = await db.query('playlists', orderBy: 'date_modified DESC');

      List<Playlist> playlists = [];
      for (final r in results) {
        final trackResults = await _database.getPlaylistTracks(r['id'] as String);
        final tracks = trackResults.map((t) => AudioTrack.fromMap(t)).toList();

        playlists.add(Playlist(
          id: r['id'] as String,
          name: r['name'] as String,
          description: r['description'] as String?,
          tracks: tracks,
          createdAt: DateTime.fromMillisecondsSinceEpoch(r['date_created'] as int),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(r['date_modified'] as int),
        ));
      }
      return playlists;
    } catch (e) {
      Logger.error('Failed to load playlists: $e');
      return [];
    }
  }

  Future<Playlist?> getById(String id) async {
    final db = await _database.database;
    final results = await db.query('playlists', where: 'id = ?', whereArgs: [id], limit: 1);
    if (results.isEmpty) return null;

    final r = results.first;
    final trackResults = await _database.getPlaylistTracks(r['id'] as String);
    final tracks = trackResults.map((t) => AudioTrack.fromMap(t)).toList();

    return Playlist(
      id: r['id'] as String,
      name: r['name'] as String,
      description: r['description'] as String?,
      tracks: tracks,
      createdAt: DateTime.fromMillisecondsSinceEpoch(r['date_created'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(r['date_modified'] as int),
    );
  }

  // ─── CRUD ─────────────────────────────────────────────────

  Future<Playlist> create(String name, {String? description, String type = 'manual'}) async {
    final id = await _database.createPlaylist(
      name: name.trim(),
      description: description?.trim(),
      type: type,
    );

    final playlist = await getById(id);
    _updateController.add(id);
    return playlist!;
  }

  Future<void> delete(String id) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete('playlist_tracks', where: 'playlist_id = ?', whereArgs: [id]);
      await txn.delete('playlists', where: 'id = ?', whereArgs: [id]);
    });
    _updateController.add(id);
  }

  Future<void> rename(String id, String newName, {String? description}) async {
    final db = await _database.database;
    await db.update('playlists', {
      'name': newName.trim(),
      'description': description?.trim(),
      'date_modified': DateTime.now().millisecondsSinceEpoch,
    }, where: 'id = ?', whereArgs: [id]);
    _updateController.add(id);
  }

  Future<void> addTrack(String playlistId, AudioTrack track) async {
    await _database.addTrackToPlaylist(playlistId, track.id);
    _updateController.add(playlistId);
  }

  Future<void> removeTrack(String playlistId, String trackId) async {
    final db = await _database.database;
    await db.delete('playlist_tracks', where: 'playlist_id = ? AND track_id = ?', whereArgs: [playlistId, trackId]);

    // Update stats
    await _updatePlaylistStats(playlistId);
    _updateController.add(playlistId);
  }

  Future<void> reorder(String playlistId, int oldIndex, int newIndex) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      final tracks = await txn.query('playlist_tracks',
        where: 'playlist_id = ?',
        whereArgs: [playlistId],
        orderBy: 'position ASC'
      );

      final mutableTracks = List<Map<String, dynamic>>.from(tracks);
      final movedTrack = mutableTracks.removeAt(oldIndex);
      mutableTracks.insert(newIndex, movedTrack);

      for (int i = 0; i < mutableTracks.length; i++) {
        await txn.update('playlist_tracks',
          {'position': i},
          where: 'playlist_id = ? AND track_id = ?',
          whereArgs: [playlistId, mutableTracks[i]['track_id']]
        );
      }
    });
    _updateController.add(playlistId);
  }

  Future<void> _updatePlaylistStats(String playlistId) async {
    final db = await _database.database;
    await db.rawQuery(
      '''
      UPDATE playlists
      SET track_count = (SELECT COUNT(*) FROM playlist_tracks WHERE playlist_id = ?),
          duration_ms = (SELECT SUM(t.duration_ms) FROM playlist_tracks pt
                         JOIN tracks t ON pt.track_id = t.id
                         WHERE pt.playlist_id = ?),
          date_modified = ?
      WHERE id = ?
    ''',
      [
        playlistId,
        playlistId,
        DateTime.now().millisecondsSinceEpoch,
        playlistId,
      ],
    );
  }

  // ─── SMART PLAYLISTS ─────────────────────────────────────

  Future<String> createSmartPlaylist({
    required String name,
    required SmartPlaylistType type,
    String? description,
  }) async {
    final id = await _database.createPlaylist(
      name: name,
      type: type.name,
      description: description,
    );

    // Save rules in smart_playlists table
    final db = await _database.database;
    await db.insert('smart_playlists', {
      'name': name,
      'rule_type': type.name,
      'params_json': jsonEncode({'type': type.name}),
      'is_auto_refresh': 1,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });

    await refreshSmartPlaylist(id, type);
    _updateController.add(id);

    return id;
  }

  Future<void> refreshAllSmartPlaylists() async {
    final db = await _database.database;
    final smartPlaylists = await db.query('playlists', where: "type != 'manual'");

    for (final playlist in smartPlaylists) {
      final type = SmartPlaylistType.values.firstWhere(
        (t) => t.name == playlist['type'],
        orElse: () => SmartPlaylistType.manual,
      );
      if (type != SmartPlaylistType.manual) {
        await refreshSmartPlaylist(playlist['id'] as String, type);
      }
    }
  }

  Future<void> refreshSmartPlaylist(String playlistId, SmartPlaylistType type) async {
    List<Map<String, dynamic>> tracks;

    switch (type) {
      case SmartPlaylistType.favorites:
        tracks = await _database.getFavoriteTracks(limit: 100);
        break;
      case SmartPlaylistType.recentlyPlayed:
        tracks = await _database.getRecentlyPlayedTracks(limit: 50);
        break;
      case SmartPlaylistType.recentlyAdded:
        tracks = await _database.getRecentlyAddedTracks(limit: 50);
        break;
      case SmartPlaylistType.mostPlayed:
        tracks = await _database.getMostPlayedTracks(limit: 50);
        break;
      case SmartPlaylistType.neverPlayed:
        tracks = await _getNeverPlayedTracks();
        break;
      case SmartPlaylistType.discoverWeekly:
        tracks = await _generateDiscoverWeekly();
        break;
      case SmartPlaylistType.dailyMix:
        tracks = await _generateDailyMix();
        break;
      default:
        tracks = [];
    }

    final db = await _database.database;

    await db.transaction((txn) async {
      await txn.delete('playlist_tracks', where: 'playlist_id = ?', whereArgs: [playlistId]);
      final now = DateTime.now().millisecondsSinceEpoch;
      for (int i = 0; i < tracks.length; i++) {
        await txn.insert('playlist_tracks', {
          'playlist_id': playlistId,
          'track_id': tracks[i]['id'],
          'position': i,
          'date_added': now,
        });
      }

      await txn.update('playlists', {
        'track_count': tracks.length,
        'date_modified': now,
      }, where: 'id = ?', whereArgs: [playlistId]);
    });

    _updateController.add(playlistId);
  }

  Future<List<Map<String, dynamic>>> _getNeverPlayedTracks() async {
    final db = await _database.database;
    return await db.query(
      'tracks',
      where: 'play_count = 0 OR play_count IS NULL',
      orderBy: 'date_added DESC',
      limit: 50,
    );
  }

  Future<List<Map<String, dynamic>>> _generateDiscoverWeekly() async {
    final db = await _database.database;
    final thirtyDaysAgo = DateTime.now()
        .subtract(const Duration(days: 30))
        .millisecondsSinceEpoch;

    final topGenres = await db.rawQuery(
      '''
      SELECT t.genre, COUNT(*) as count
      FROM listening_history lh
      JOIN tracks t ON lh.track_id = t.id
      WHERE lh.played_at > ? AND t.genre IS NOT NULL
      GROUP BY t.genre
      ORDER BY count DESC
      LIMIT 5
    ''',
      [thirtyDaysAgo],
    );

    if (topGenres.isEmpty) {
      return await _database.getAllTracks(orderBy: 'RANDOM()', limit: 30);
    }

    final genreList = topGenres.map((g) => g['genre'] as String).toList();
    final placeholders = List.filled(genreList.length, '?').join(',');

    return await db.rawQuery('''
      SELECT t.* FROM tracks t
      WHERE t.genre IN ($placeholders)
        AND (t.play_count = 0 OR t.play_count IS NULL)
      ORDER BY RANDOM()
      LIMIT 30
    ''', genreList);
  }

  Future<List<Map<String, dynamic>>> _generateDailyMix() async {
    final db = await _database.database;
    final mix = <Map<String, dynamic>>[];

    final favorites = await db.rawQuery('''
      SELECT t.* FROM tracks t
      WHERE t.is_favorite = 1 OR t.play_count > 10
      ORDER BY RANDOM()
      LIMIT 12
    ''');
    mix.addAll(favorites);

    final recent = await db.rawQuery('''
      SELECT DISTINCT t.* FROM tracks t
      JOIN listening_history lh ON t.id = lh.track_id
      ORDER BY lh.played_at DESC
      LIMIT 9
    ''');
    mix.addAll(recent);

    final variety = await db.rawQuery('''
      SELECT t.* FROM tracks t
      WHERE t.genre IN (
        SELECT DISTINCT genre FROM tracks 
        WHERE is_favorite = 1 OR play_count > 5
      )
      ORDER BY RANDOM()
      LIMIT 9
    ''');
    mix.addAll(variety);

    mix.shuffle();
    return mix.take(30).toList();
  }

  Future<void> createDefaultSmartPlaylists() async {
    final db = await _database.database;
    final existing = await db.query('playlists', where: "type != 'manual'");

    if (existing.isEmpty) {
      await createSmartPlaylist(
        name: 'Favorites',
        type: SmartPlaylistType.favorites,
        description: 'Your favorite tracks',
      );

      await createSmartPlaylist(
        name: 'Recently Played',
        type: SmartPlaylistType.recentlyPlayed,
        description: 'Tracks you listened to recently',
      );

      await createSmartPlaylist(
        name: 'Most Played',
        type: SmartPlaylistType.mostPlayed,
        description: 'Your most played tracks',
      );

      await createSmartPlaylist(
        name: 'Discover Weekly',
        type: SmartPlaylistType.discoverWeekly,
        description: 'New music based on your taste',
      );

      await createSmartPlaylist(
        name: 'Daily Mix',
        type: SmartPlaylistType.dailyMix,
        description: 'Personalized daily selection',
      );
    }
  }

  void dispose() {
    _updateController.close();
  }
}

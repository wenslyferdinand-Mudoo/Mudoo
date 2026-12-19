import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/playlist_model.dart';
import '../../models/audio_track.dart';
import '../database/database_service.dart';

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
/// Persistance via SharedPreferences (JSON) + SQLite for smart playlists.
/// Clé : mudoo_playlists
class PlaylistService {
  PlaylistService._();

  static const String _kKey = 'mudoo_playlists';
  static const String _kSmartKey = 'mudoo_smart_playlists';

  static final MudooDatabase _database = MudooDatabase.instance;
  static final _updateController = StreamController<String>.broadcast();

  /// Stream of playlist update events
  static Stream<String> get updateStream => _updateController.stream;

  // ─── Read ─────────────────────────────────────────────────

  static Future<List<Playlist>> loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kKey);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => Playlist.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ─── Write ────────────────────────────────────────────────

  static Future<void> _persist(List<Playlist> all) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kKey,
        jsonEncode(all.map((p) => p.toMap()).toList()),
      );
    } catch (_) {}
  }

  // ─── CRUD ─────────────────────────────────────────────────

  static Future<Playlist> create(String name, {String? description}) async {
    final all = await loadAll();
    final playlist = Playlist(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name.trim(),
      description: description?.trim(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    all.add(playlist);
    await _persist(all);
    _updateController.add(playlist.id);
    return playlist;
  }

  static Future<void> delete(String id) async {
    final all = await loadAll();
    all.removeWhere((p) => p.id == id);
    await _persist(all);
    _updateController.add(id);
  }

  static Future<void> rename(
    String id,
    String newName, {
    String? description,
  }) async {
    final all = await loadAll();
    final i = all.indexWhere((p) => p.id == id);
    if (i == -1) return;
    all[i] = all[i].copyWith(
      name: newName.trim(),
      description: description?.trim(),
      updatedAt: DateTime.now(),
    );
    await _persist(all);
    _updateController.add(id);
  }

  static Future<void> addTrack(String playlistId, AudioTrack track) async {
    final all = await loadAll();
    final i = all.indexWhere((p) => p.id == playlistId);
    if (i == -1) return;
    all[i] = all[i].addTrack(track);
    await _persist(all);
    _updateController.add(playlistId);
  }

  static Future<void> removeTrack(String playlistId, String trackId) async {
    final all = await loadAll();
    final i = all.indexWhere((p) => p.id == playlistId);
    if (i == -1) return;
    all[i] = all[i].removeTrack(trackId);
    await _persist(all);
    _updateController.add(playlistId);
  }

  static Future<void> reorder(
    String playlistId,
    int oldIndex,
    int newIndex,
  ) async {
    final all = await loadAll();
    final i = all.indexWhere((p) => p.id == playlistId);
    if (i == -1) return;
    all[i] = all[i].reorder(oldIndex, newIndex);
    await _persist(all);
    _updateController.add(playlistId);
  }

  // ─── SMART PLAYLISTS ─────────────────────────────────────

  /// Create a smart auto-generated playlist
  static Future<String> createSmartPlaylist({
    required String name,
    required SmartPlaylistType type,
    String? description,
  }) async {
    final id = 'smart_${DateTime.now().millisecondsSinceEpoch}';
    final prefs = await SharedPreferences.getInstance();

    final smartPlaylists = await _loadSmartPlaylists();
    smartPlaylists.add({
      'id': id,
      'name': name,
      'type': type.name,
      'description': description,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });

    await prefs.setString(_kSmartKey, jsonEncode(smartPlaylists));

    // Generate initial tracks
    await refreshSmartPlaylist(id, type);
    _updateController.add(id);

    return id;
  }

  static Future<List<Map<String, dynamic>>> _loadSmartPlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kSmartKey);
      if (raw == null || raw.isEmpty) return [];
      return (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  /// Refresh all smart playlists with current data
  static Future<void> refreshAllSmartPlaylists() async {
    final smartPlaylists = await _loadSmartPlaylists();

    for (final playlist in smartPlaylists) {
      final type = SmartPlaylistType.values.firstWhere(
        (t) => t.name == playlist['type'],
        orElse: () => SmartPlaylistType.manual,
      );
      await refreshSmartPlaylist(playlist['id'] as String, type);
    }
  }

  /// Maps a [SmartPlaylistType] to the `playlists.type` values allowed by the
  /// schema CHECK constraint: manual, smart, favorites, recently_played,
  /// recently_added, most_played, discover.
  static String _schemaPlaylistType(SmartPlaylistType type) =>
      switch (type) {
        SmartPlaylistType.manual => 'manual',
        SmartPlaylistType.favorites => 'favorites',
        SmartPlaylistType.recentlyPlayed => 'recently_played',
        SmartPlaylistType.recentlyAdded => 'recently_added',
        SmartPlaylistType.mostPlayed => 'most_played',
        SmartPlaylistType.discoverWeekly => 'discover',
        SmartPlaylistType.neverPlayed ||
        SmartPlaylistType.dailyMix =>
          'smart',
      };

  /// Refresh a specific smart playlist
  static Future<void> refreshSmartPlaylist(
    String playlistId,
    SmartPlaylistType type,
  ) async {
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

    // Store in database as a virtual playlist
    final db = await _database.database;

    await db.transaction((txn) async {
      final now = DateTime.now().millisecondsSinceEpoch;

      // Upsert the parent row first so playlist_tracks foreign keys stay
      // valid. No REPLACE: it would delete the row and cascade-delete
      // playlist_tracks on every regeneration.
      final existing = await txn.query(
        'playlists',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [playlistId],
        limit: 1,
      );
      if (existing.isEmpty) {
        await txn.insert('playlists', {
          'id': playlistId,
          'name': type.name,
          'type': _schemaPlaylistType(type),
          'track_count': tracks.length,
          'date_created': now,
          'date_modified': now,
        });
      } else {
        await txn.update(
          'playlists',
          {
            'name': type.name,
            'type': _schemaPlaylistType(type),
            'track_count': tracks.length,
            'date_modified': now,
          },
          where: 'id = ?',
          whereArgs: [playlistId],
        );
      }

      // Replace members inside the same transaction.
      await txn.delete(
        'playlist_tracks',
        where: 'playlist_id = ?',
        whereArgs: [playlistId],
      );
      for (int i = 0; i < tracks.length; i++) {
        await txn.insert('playlist_tracks', {
          'playlist_id': playlistId,
          'track_id': tracks[i]['id'],
          'position': i,
          'date_added': now,
        });
      }
    });

    _updateController.add(playlistId);
  }

  static Future<List<Map<String, dynamic>>> _getNeverPlayedTracks() async {
    final db = await _database.database;
    return await db.query(
      'tracks',
      where: 'play_count = 0 OR play_count IS NULL',
      orderBy: 'date_added DESC',
      limit: 50,
    );
  }

  static Future<List<Map<String, dynamic>>> _generateDiscoverWeekly() async {
    final db = await _database.database;
    final thirtyDaysAgo = DateTime.now()
        .subtract(const Duration(days: 30))
        .millisecondsSinceEpoch;

    // Get top genres from listening history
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

    // Get unplayed tracks from those genres
    final tracks = await db.rawQuery('''
      SELECT t.* FROM tracks t
      WHERE t.genre IN ($placeholders)
        AND (t.play_count = 0 OR t.play_count IS NULL)
      ORDER BY RANDOM()
      LIMIT 30
    ''', genreList);

    return tracks;
  }

  static Future<List<Map<String, dynamic>>> _generateDailyMix() async {
    final db = await _database.database;
    final mix = <Map<String, dynamic>>[];

    // 40% favorites
    final favorites = await db.rawQuery('''
      SELECT t.* FROM tracks t
      WHERE t.is_favorite = 1 OR t.play_count > 10
      ORDER BY RANDOM()
      LIMIT 12
    ''');
    mix.addAll(favorites);

    // 30% recently played
    final recent = await db.rawQuery('''
      SELECT DISTINCT t.* FROM tracks t
      JOIN listening_history lh ON t.id = lh.track_id
      ORDER BY lh.played_at DESC
      LIMIT 9
    ''');
    mix.addAll(recent);

    // 30% variety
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

  /// Get tracks for a smart playlist
  static Future<List<Map<String, dynamic>>> getSmartPlaylistTracks(
    String playlistId,
  ) async {
    return await _database.getPlaylistTracks(playlistId);
  }

  /// Create default smart playlists if none exist
  static Future<void> createDefaultSmartPlaylists() async {
    final existing = await _loadSmartPlaylists();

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

  static void dispose() {
    _updateController.close();
  }
}

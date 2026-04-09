import 'dart:convert';
import '../../media_library/models/media_track.dart';
import '../../media_library/services/media_index.dart';
import '../../../core_engine/storage/sqlite_helper.dart';
import '../../../utils/logger.dart';

/// Playlist type classification.
enum PlaylistType { manual, smart, collaborative, system }

/// A Mudoo playlist (offline-first).
class MudooPlaylist {
  final String id;
  final String name;
  final String? description;
  final String? coverPath;
  final PlaylistType type;
  final List<String> trackIds;   // Ordered track IDs
  final DateTime createdAt;
  final DateTime updatedAt;

  const MudooPlaylist({
    required this.id,
    required this.name,
    this.description,
    this.coverPath,
    this.type = PlaylistType.manual,
    this.trackIds = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  int get trackCount => trackIds.length;
  bool get isEmpty => trackIds.isEmpty;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'description': description,
    'cover_path': coverPath,
    'type': type.name,
    'track_ids_json': jsonEncode(trackIds),
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
  };

  factory MudooPlaylist.fromMap(Map<String, dynamic> m) => MudooPlaylist(
    id: m['id'] as String,
    name: m['name'] as String,
    description: m['description'] as String?,
    coverPath: m['cover_path'] as String?,
    type: PlaylistType.values.firstWhere(
      (t) => t.name == m['type'],
      orElse: () => PlaylistType.manual,
    ),
    trackIds: List<String>.from(
      jsonDecode(m['track_ids_json'] as String? ?? '[]') as List,
    ),
    createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int),
  );

  MudooPlaylist copyWith({
    String? name,
    String? description,
    String? coverPath,
    PlaylistType? type,
    List<String>? trackIds,
    DateTime? updatedAt,
  }) => MudooPlaylist(
    id: id,
    name: name ?? this.name,
    description: description ?? this.description,
    coverPath: coverPath ?? this.coverPath,
    type: type ?? this.type,
    trackIds: trackIds ?? this.trackIds,
    createdAt: createdAt,
    updatedAt: updatedAt ?? DateTime.now(),
  );
}

/// Complete offline playlist management service.
///
/// Features:
///   - Manual playlists (create, edit, reorder, delete)
///   - Smart playlists (most played, recently added, recently played, favorites)
///   - Collaborative playlists via local share (export/import via .mudoo format)
///   - All data stored locally in SQLite
class PlaylistService {
  final SQLiteHelper _db;
  final MediaIndex _index;

  static const String _table = 'mudoo_playlists';

  PlaylistService({
    SQLiteHelper? db,
    MediaIndex? index,
  })  : _db = db ?? SQLiteHelper(),
        _index = index ?? MediaIndex.instance;

  // ── Initialization ─────────────────────────────────────────

  /// Ensure the playlists table exists.
  Future<void> initialize() async {
    final db = await _db.database;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_table (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        cover_path TEXT,
        type TEXT NOT NULL DEFAULT 'manual',
        track_ids_json TEXT NOT NULL DEFAULT '[]',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  // ── CRUD ───────────────────────────────────────────────────

  Future<MudooPlaylist> create({
    required String name,
    String? description,
    PlaylistType type = PlaylistType.manual,
    List<String> trackIds = const [],
  }) async {
    final now = DateTime.now();
    final playlist = MudooPlaylist(
      id: 'pl_${now.millisecondsSinceEpoch}',
      name: name,
      description: description,
      type: type,
      trackIds: trackIds,
      createdAt: now,
      updatedAt: now,
    );
    await _db.insert(_table, playlist.toMap());
    Logger.info('PlaylistService: created "$name"');
    return playlist;
  }

  Future<List<MudooPlaylist>> getAll() async {
    final rows = await _db.query(_table, orderBy: 'updated_at DESC');
    return rows.map(MudooPlaylist.fromMap).toList();
  }

  Future<MudooPlaylist?> getById(String id) async {
    final rows = await _db.query(_table, where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return MudooPlaylist.fromMap(rows.first);
  }

  Future<void> update(MudooPlaylist playlist) async {
    await _db.update(
      _table,
      playlist.copyWith(updatedAt: DateTime.now()).toMap(),
      where: 'id = ?',
      whereArgs: [playlist.id],
    );
  }

  Future<void> delete(String id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
    Logger.info('PlaylistService: deleted $id');
  }

  // ── Track management ───────────────────────────────────────

  Future<MudooPlaylist?> addTrack(String playlistId, String trackId) async {
    final pl = await getById(playlistId);
    if (pl == null) return null;
    if (pl.trackIds.contains(trackId)) return pl;
    final updated = pl.copyWith(trackIds: [...pl.trackIds, trackId]);
    await update(updated);
    return updated;
  }

  Future<MudooPlaylist?> removeTrack(String playlistId, String trackId) async {
    final pl = await getById(playlistId);
    if (pl == null) return null;
    final updated = pl.copyWith(
      trackIds: pl.trackIds.where((id) => id != trackId).toList(),
    );
    await update(updated);
    return updated;
  }

  Future<MudooPlaylist?> reorderTrack(
    String playlistId,
    int oldIndex,
    int newIndex,
  ) async {
    final pl = await getById(playlistId);
    if (pl == null) return null;
    final ids = List<String>.from(pl.trackIds);
    final id = ids.removeAt(oldIndex);
    ids.insert(newIndex > oldIndex ? newIndex - 1 : newIndex, id);
    final updated = pl.copyWith(trackIds: ids);
    await update(updated);
    return updated;
  }

  // ── Smart playlists ────────────────────────────────────────

  /// Generate all system smart playlists.
  Future<List<MudooPlaylist>> generateSmartPlaylists({int limit = 30}) async {
    await _index.initialize();
    final now = DateTime.now();

    final mostPlayed = await _index.getMostPlayed(limit: limit);
    final recentlyAdded = await _index.getRecentlyAdded(limit: limit);
    final recentlyPlayed = await _index.getRecentlyPlayed(limit: limit);
    final favorites = await _index.getFavorites(limit: limit);

    return [
      MudooPlaylist(
        id: 'smart_most_played',
        name: 'Most Played',
        description: 'Tracks you can\'t stop listening to',
        type: PlaylistType.smart,
        trackIds: mostPlayed.map((t) => t.id).toList(),
        createdAt: now,
        updatedAt: now,
      ),
      MudooPlaylist(
        id: 'smart_recently_added',
        name: 'Recently Added',
        description: 'Fresh additions to your library',
        type: PlaylistType.smart,
        trackIds: recentlyAdded.map((t) => t.id).toList(),
        createdAt: now,
        updatedAt: now,
      ),
      MudooPlaylist(
        id: 'smart_recently_played',
        name: 'Recently Played',
        description: 'Your recent listening session',
        type: PlaylistType.smart,
        trackIds: recentlyPlayed.map((t) => t.id).toList(),
        createdAt: now,
        updatedAt: now,
      ),
      MudooPlaylist(
        id: 'smart_favorites',
        name: 'Favorites',
        description: 'All your loved tracks',
        type: PlaylistType.smart,
        trackIds: favorites.map((t) => t.id).toList(),
        createdAt: now,
        updatedAt: now,
      ),
    ];
  }

  /// Resolve track IDs to full [MediaTrack] objects.
  Future<List<MediaTrack>> resolveTracks(MudooPlaylist playlist) async {
    await _index.initialize();
    final tracks = <MediaTrack>[];
    for (final id in playlist.trackIds) {
      final track = await _index.getById(id);
      if (track != null) {
        tracks.add(track);
      }
    }
    return tracks;
  }

  // ── Export / Import (for collaborative local share) ────────

  Map<String, dynamic> exportPlaylist(MudooPlaylist playlist) => {
    'mudoo_playlist_v1': true,
    'playlist': playlist.toMap(),
    'exported_at': DateTime.now().toIso8601String(),
  };

  MudooPlaylist? importPlaylist(Map<String, dynamic> data) {
    if (data['mudoo_playlist_v1'] != true) return null;
    final plMap = data['playlist'] as Map<String, dynamic>?;
    if (plMap == null) return null;
    return MudooPlaylist.fromMap(plMap).copyWith(
      updatedAt: DateTime.now(),
    );
  }
}

import 'dart:convert';
import '../../core/database/database_service.dart';
import '../../models/audio_track.dart';
import '../../models/playlist_model.dart';
import '../../utils/logger.dart';

/// Built-in smart playlist rule types.
enum SmartPlaylistRule {
  mostPlayed,
  recentlyAdded,
  recentlyPlayed,
  favorites,
  byGenre,
  byArtist,
  byMood,
  neverPlayed,
  leastPlayed,
  discoverWeekly,    // ML-style local scoring
  dailyMix,         // Genre + mood cluster
}

/// Smart playlist definition.
class SmartPlaylistDefinition {
  final int? id;
  final String name;
  final SmartPlaylistRule ruleType;
  final Map<String, dynamic> params;  // Rule-specific params
  final bool isAutoRefresh;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SmartPlaylistDefinition({
    this.id,
    required this.name,
    required this.ruleType,
    this.params = const {},
    this.isAutoRefresh = true,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'rule_type': ruleType.name,
    'params_json': jsonEncode(params),
    'is_auto_refresh': isAutoRefresh ? 1 : 0,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
  };

  factory SmartPlaylistDefinition.fromMap(Map<String, dynamic> m) =>
      SmartPlaylistDefinition(
        id: m['id'] as int?,
        name: m['name'] as String,
        ruleType: SmartPlaylistRule.values.firstWhere(
          (r) => r.name == m['rule_type'],
          orElse: () => SmartPlaylistRule.mostPlayed,
        ),
        params: jsonDecode(m['params_json'] as String? ?? '{}') as Map<String, dynamic>,
        isAutoRefresh: (m['is_auto_refresh'] as int? ?? 1) == 1,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int),
      );
}

/// Executes smart playlist rules entirely on local data.
///
/// All rules operate on:
///   - [listening_history] (play counts, timestamps, duration)
///   - [tracks.is_favorite] (favorite tracks)
///   - Provided full track library
///
/// Zero network calls. Fully offline. Zero performance impact when not active.
class SmartPlaylistEngine {
  final MudooDatabase _db;

  SmartPlaylistEngine({MudooDatabase? db}) : _db = db ?? MudooDatabase();

  // ── System playlists (always available) ───────────────────

  /// Generate all built-in system playlists in one call.
  Future<List<Playlist>> generateSystemPlaylists(
    List<AudioTrack> library,
  ) async {
    final results = await Future.wait([
      generate(SmartPlaylistDefinition(
        name: '🔥 Most Played',
        ruleType: SmartPlaylistRule.mostPlayed,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ), library),
      generate(SmartPlaylistDefinition(
        name: '🆕 Recently Added',
        ruleType: SmartPlaylistRule.recentlyAdded,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ), library),
      generate(SmartPlaylistDefinition(
        name: '🕐 Recently Played',
        ruleType: SmartPlaylistRule.recentlyPlayed,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ), library),
      generate(SmartPlaylistDefinition(
        name: '❤️ Favorites',
        ruleType: SmartPlaylistRule.favorites,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ), library),
      generate(SmartPlaylistDefinition(
        name: '🔭 Discover Weekly',
        ruleType: SmartPlaylistRule.discoverWeekly,
        params: {'limit': 25},
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ), library),
      generate(SmartPlaylistDefinition(
        name: '🎵 Daily Mix',
        ruleType: SmartPlaylistRule.dailyMix,
        params: {'limit': 20},
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ), library),
    ]);
    return results;
  }

  // ── Rule engine ────────────────────────────────────────────

  Future<Playlist> generate(
    SmartPlaylistDefinition def,
    List<AudioTrack> library,
  ) async {
    Logger.debug('SmartPlaylist: generating "${def.name}"...');
    final tracks = await _applyRule(def, library);
    return Playlist(
      id: 'smart_${def.ruleType.name}',
      name: def.name,
      description: _description(def.ruleType),
      tracks: tracks,
      type: _mapRuleToType(def.ruleType),
      createdAt: def.createdAt,
      updatedAt: DateTime.now(),
      trackCount: tracks.length,
      durationMs: tracks.fold(0, (sum, t) => sum + t.durationMs),
    );
  }

  PlaylistType _mapRuleToType(SmartPlaylistRule rule) {
    switch (rule) {
      case SmartPlaylistRule.mostPlayed: return PlaylistType.most_played;
      case SmartPlaylistRule.recentlyAdded: return PlaylistType.recently_added;
      case SmartPlaylistRule.recentlyPlayed: return PlaylistType.recently_played;
      case SmartPlaylistRule.favorites: return PlaylistType.favorites;
      case SmartPlaylistRule.discoverWeekly:
      case SmartPlaylistRule.dailyMix: return PlaylistType.discover;
      default: return PlaylistType.smart;
    }
  }

  Future<List<AudioTrack>> _applyRule(
    SmartPlaylistDefinition def,
    List<AudioTrack> library,
  ) async {
    final limit = def.params['limit'] as int? ?? 30;
    switch (def.ruleType) {
      case SmartPlaylistRule.mostPlayed:
        return _mostPlayed(library, limit: limit);
      case SmartPlaylistRule.recentlyAdded:
        return _recentlyAdded(library, limit: limit);
      case SmartPlaylistRule.recentlyPlayed:
        return _recentlyPlayed(library, limit: limit);
      case SmartPlaylistRule.favorites:
        return _favorites(library, limit: limit);
      case SmartPlaylistRule.neverPlayed:
        return _neverPlayed(library, limit: limit);
      case SmartPlaylistRule.leastPlayed:
        return _leastPlayed(library, limit: limit);
      case SmartPlaylistRule.discoverWeekly:
        return _discoverWeekly(library, limit: limit);
      case SmartPlaylistRule.dailyMix:
        return _dailyMix(library, limit: limit);
      case SmartPlaylistRule.byGenre:
        final genre = def.params['genre'] as String? ?? '';
        return library.where((t) =>
          t.genre?.toLowerCase() == genre.toLowerCase()).take(limit).toList();
      case SmartPlaylistRule.byArtist:
        final artist = def.params['artist'] as String? ?? '';
        return library.where((t) =>
          t.artist.toLowerCase() == artist.toLowerCase()).take(limit).toList();
      case SmartPlaylistRule.byMood:
        return _byMood(library, def.params['mood'] as String? ?? '', limit: limit);
    }
  }

  Future<List<AudioTrack>> _mostPlayed(List<AudioTrack> lib, {required int limit}) async {
    final db = await _db.database;
    final rows = await db.query(
      'listening_history',
      orderBy: 'track_id, played_at DESC',
    );
    final counts = <String, int>{};
    for (final r in rows) {
      final id = r['track_id'] as String? ?? '';
      counts[id] = (counts[id] ?? 0) + 1;
    }
    final sorted = lib.toList()
      ..sort((a, b) => (counts[b.id] ?? 0).compareTo(counts[a.id] ?? 0));
    return sorted.take(limit).toList();
  }

  Future<List<AudioTrack>> _recentlyAdded(List<AudioTrack> lib, {required int limit}) {
    final sorted = lib.toList()
      ..sort((a, b) => (b.lastModified ?? DateTime(2000))
          .compareTo(a.lastModified ?? DateTime(2000)));
    return Future.value(sorted.take(limit).toList());
  }

  Future<List<AudioTrack>> _recentlyPlayed(List<AudioTrack> lib, {required int limit}) async {
    final db = await _db.database;
    final rows = await db.query(
      'listening_history',
      orderBy: 'played_at DESC',
      limit: limit * 2,
    );
    final seen = <String>{};
    final ids = <String>[];
    for (final r in rows) {
      final id = r['track_id'] as String? ?? '';
      if (!seen.contains(id)) { seen.add(id); ids.add(id); }
    }
    final trackMap = {for (final t in lib) t.id: t};
    return ids.where(trackMap.containsKey).map((id) => trackMap[id]!).take(limit).toList();
  }

  Future<List<AudioTrack>> _favorites(List<AudioTrack> lib, {required int limit}) async {
    final db = await _db.database;
    final rows = await db.query(
      'tracks',
      where: 'is_favorite = 1',
      orderBy: 'last_played DESC',
      limit: limit,
    );
    final ids = rows.map((r) => r['id'] as String).toSet();
    return lib.where((t) => ids.contains(t.id)).take(limit).toList();
  }

  Future<List<AudioTrack>> _neverPlayed(List<AudioTrack> lib, {required int limit}) async {
    final db = await _db.database;
    final rows = await db.query('listening_history');
    final played = rows.map((r) => r['track_id'] as String? ?? '').toSet();
    return lib.where((t) => !played.contains(t.id)).take(limit).toList();
  }

  Future<List<AudioTrack>> _leastPlayed(List<AudioTrack> lib, {required int limit}) async {
    final db = await _db.database;
    final rows = await db.query('listening_history');
    final counts = <String, int>{};
    for (final r in rows) {
      final id = r['track_id'] as String? ?? '';
      counts[id] = (counts[id] ?? 0) + 1;
    }
    final sorted = lib.toList()
      ..sort((a, b) => (counts[a.id] ?? 0).compareTo(counts[b.id] ?? 0));
    return sorted.take(limit).toList();
  }

  /// Discover Weekly: scores tracks by co-play patterns and genre diversity.
  /// Pure local heuristic — no ML model needed.
  Future<List<AudioTrack>> _discoverWeekly(List<AudioTrack> lib, {required int limit}) async {
    final db = await _db.database;
    final rows = await db.query('listening_history', orderBy: 'played_at DESC', limit: 200);
    final played = rows.map((r) => r['track_id'] as String? ?? '').toSet();
    final recentGenres = <String, int>{};

    // ⚡ Performance Optimization:
    // Build an O(1) track lookup map once to avoid O(R * N) linear scans via lib.firstWhere
    final trackMap = {for (final t in lib) t.id: t};

    for (final r in rows) {
      final id = r['track_id'] as String? ?? '';
      final track = trackMap[id];
      if (track != null) {
        final genre = track.genre ?? 'Unknown';
        recentGenres[genre] = (recentGenres[genre] ?? 0) + 1;
      }
    }

    // Score unplayed tracks higher if genre matches listening history
    final unplayed = lib.where((t) => !played.contains(t.id)).toList();
    unplayed.sort((a, b) {
      final scoreA = recentGenres[a.genre ?? ''] ?? 0;
      final scoreB = recentGenres[b.genre ?? ''] ?? 0;
      return scoreB.compareTo(scoreA);
    });
    return unplayed.take(limit).toList();
  }

  /// Daily Mix: blends top genre with mood diversity.
  Future<List<AudioTrack>> _dailyMix(List<AudioTrack> lib, {required int limit}) async {
    final mostPlayed = await _mostPlayed(lib, limit: 10);
    if (mostPlayed.isEmpty) return lib.take(limit).toList();

    final seedGenre = mostPlayed.first.genre ?? '';
    // ⚡ Performance Optimization:
    // Pre-compute a Set of IDs for O(1) containment checks instead of O(M) scans via .any()
    final mostPlayedIds = mostPlayed.map((p) => p.id).toSet();
    final candidates = lib.where((t) =>
      t.genre == seedGenre && !mostPlayedIds.contains(t.id)).toList();

    // Blend: 50% same genre + 50% from other genres
    final halfLimit = limit ~/ 2;
    final sameGenre = candidates.take(halfLimit).toList();
    final other = lib
        .where((t) => t.genre != seedGenre)
        .take(limit - sameGenre.length)
        .toList();

    return [...sameGenre, ...other]..shuffle();
  }

  List<AudioTrack> _byMood(List<AudioTrack> lib, String mood, {required int limit}) {
    // Heuristic: map mood to genre keywords
    final moodGenreMap = {
      'energetic': ['hip-hop', 'rap', 'electronic', 'dance', 'pop'],
      'calm':      ['classical', 'jazz', 'ambient', 'acoustic', 'piano'],
      'focus':     ['lofi', 'ambient', 'instrumental', 'study'],
      'intense':   ['rock', 'metal', 'punk', 'alternative'],
    };
    final genres = moodGenreMap[mood.toLowerCase()] ?? [];
    return lib
        .where((t) => genres.any((g) =>
            t.genre?.toLowerCase().contains(g) ?? false))
        .take(limit)
        .toList();
  }

  String _description(SmartPlaylistRule rule) {
    switch (rule) {
      case SmartPlaylistRule.mostPlayed:      return 'Tracks you can\'t stop listening to';
      case SmartPlaylistRule.recentlyAdded:   return 'Fresh additions to your library';
      case SmartPlaylistRule.recentlyPlayed:  return 'Your recent listening session';
      case SmartPlaylistRule.favorites:       return 'All your loved tracks';
      case SmartPlaylistRule.discoverWeekly:  return 'New discoveries based on your taste';
      case SmartPlaylistRule.dailyMix:        return 'A personalized mix for today';
      case SmartPlaylistRule.neverPlayed:     return 'Tracks waiting to be discovered';
      case SmartPlaylistRule.leastPlayed:     return 'Forgotten gems in your library';
      default:                                return '';
    }
  }

  // ── Persistence ────────────────────────────────────────────

  Future<int> saveDefinition(SmartPlaylistDefinition def) async {
    final db = await _db.database;
    return db.insert('smart_playlists', def.toMap());
  }

  Future<List<SmartPlaylistDefinition>> loadAllDefinitions() async {
    final db = await _db.database;
    final rows = await db.query('smart_playlists', orderBy: 'updated_at DESC');
    return rows.map(SmartPlaylistDefinition.fromMap).toList();
  }
}

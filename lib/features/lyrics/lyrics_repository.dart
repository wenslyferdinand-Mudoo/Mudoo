import 'package:sqflite/sqflite.dart';
import '../../core/database/database_service.dart';
import 'lyrics_model.dart';

/// LRC timestamp pattern: [mm:ss.xx] or [mm:ss:xx]
final _lrcLinePattern = RegExp(r'^\[(\d+):(\d+)[.:]([\d]+)\]\s*(.*)$');

/// Parses raw LRC content into [LyricLine] list.
List<LyricLine> parseLrc(String content, {int lyricsId = 0}) {
  final lines = <LyricLine>[];
  int tempId = 0;
  for (final rawLine in content.split('\n')) {
    final trimmed = rawLine.trim();
    final match = _lrcLinePattern.firstMatch(trimmed);
    if (match == null) continue;

    final minutes = int.parse(match.group(1)!);
    final seconds = int.parse(match.group(2)!);
    final frac = match.group(3)!;
    final text = match.group(4)!.trim();
    if (text.isEmpty) continue;

    // Fractional: 2-digit = centiseconds, 3-digit = milliseconds
    final ms = frac.length >= 3
        ? int.parse(frac.substring(0, 3))
        : int.parse(frac) * 10;

    lines.add(
      LyricLine(
        id: tempId++,
        lyricsId: lyricsId,
        timestampMs: (minutes * 60 + seconds) * 1000 + ms,
        text: text,
      ),
    );
  }
  lines.sort((a, b) => a.timestampMs.compareTo(b.timestampMs));
  return lines;
}

/// Persist and retrieve lyrics from SQLite using MudooDatabase.
class LyricsRepository {
  final MudooDatabase _db;

  LyricsRepository({MudooDatabase? db}) : _db = db ?? MudooDatabase();

  // ── Write ─────────────────────────────────────────────────

  /// Save lyrics for [trackId].
  /// If user-edited lyrics already exist, they are NEVER overwritten unless
  /// [forceOverwrite] is true (user action only).
  Future<int> save(Lyrics lyrics, {bool forceOverwrite = false}) async {
    final existing = await getForSong(lyrics.songId);

    if (existing != null && existing.isUserEdited && !forceOverwrite) {
      return existing.id!;
    }

    // For FTS, we want the plain text even if it's synced
    String plainText = lyrics.content;
    if (lyrics.isSynced) {
      // Strip timestamps for plain_text if possible
      final lines = lyrics.lines.isNotEmpty ? lyrics.lines : parseLrc(lyrics.content);
      if (lines.isNotEmpty) {
        plainText = lines.map((l) => l.text).join('\n');
      }
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final row = {
      'track_id': lyrics.songId,
      'source': lyrics.source.name,
      'is_synced': lyrics.isSynced ? 1 : 0,
      'plain_text': plainText,
      'synced_data': lyrics.isSynced ? lyrics.content : null,
      'last_modified': now,
      'date_fetched': lyrics.createdAt.millisecondsSinceEpoch,
    };

    final db = await _db.database;
    final id = await db.insert(
      'lyrics',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    return id;
  }

  // ── Read ──────────────────────────────────────────────────

  /// Returns lyrics for a song with parsed lines attached.
  Future<Lyrics?> getForSong(String songId) async {
    final db = await _db.database;
    final rows = await db.query(
      'lyrics',
      where: 'track_id = ?',
      whereArgs: [songId],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    final data = rows.first;
    final isSynced = (data['is_synced'] as int? ?? 0) == 1;
    final content = isSynced
        ? (data['synced_data'] as String? ?? data['plain_text'] as String)
        : (data['plain_text'] as String);

    final lyricsId = data['id'] as int;
    List<LyricLine> lines = [];
    if (isSynced) {
      lines = parseLrc(content, lyricsId: lyricsId);
    }

    // Mapping back to model
    return Lyrics(
      id: lyricsId,
      songId: songId,
      content: content,
      format: isSynced ? LyricsFormat.lrc : LyricsFormat.plain,
      isSynced: isSynced,
      source: LyricsSource.values.firstWhere(
        (s) => s.name == data['source'],
        orElse: () => LyricsSource.local,
      ),
      createdAt: DateTime.fromMillisecondsSinceEpoch(data['date_fetched'] as int? ?? 0),
      isUserEdited: data['source'] == LyricsSource.userEdited.name,
      lines: lines,
    );
  }

  /// Full-text search across all stored lyrics using FTS5.
  Future<List<String>> searchLyrics(String query) async {
    // MudooDatabase has built-in triggers and search method
    final results = await _db.searchLyrics(query);
    return results.map((r) => r['track_id'] as String).toList();
  }

  // ── Delete ────────────────────────────────────────────────

  Future<void> deleteForSong(String songId) async {
    final db = await _db.database;
    await db.delete('lyrics', where: 'track_id = ?', whereArgs: [songId]);
  }

  Future<bool> hasLyrics(String songId) async {
    final db = await _db.database;
    final rows = await db.query(
      'lyrics',
      where: 'track_id = ?',
      whereArgs: [songId],
      columns: ['id'],
    );
    return rows.isNotEmpty;
  }

  /// Get all track IDs that have lyrics stored.
  Future<List<String>> getAllTrackIds() async {
    final db = await _db.database;
    final results = await db.query('lyrics', columns: ['track_id']);
    return results.map((r) => r['track_id'] as String).toList();
  }
}

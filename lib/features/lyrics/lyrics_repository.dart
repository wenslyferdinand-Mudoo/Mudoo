import 'package:sqflite/sqflite.dart';

import '../../core/database/database_service.dart';
import 'lyrics_model.dart';

/// LRC timestamp pattern: [mm:ss.xx] or [mm:ss:xx]
final _lrcLinePattern = RegExp(r'^\[(\d+):(\d+)[.:]([\d]+)\]\s*(.*)$');

/// Parses raw LRC content into [LyricLine] list.
List<LyricLine> parseLrc(String content, [int lyricsId = 0]) {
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

/// Maps the public [Lyrics] model (column-agnostic) onto the `lyrics` table
/// columns owned by [MudooDatabase] (`track_id`, not `song_id`).
Map<String, dynamic> _toRow(Lyrics lyrics) => {
  'track_id': lyrics.songId,
  'source': lyrics.source.name,
  'is_synced': lyrics.isSynced ? 1 : 0,
  'plain_text': lyrics.isSynced ? null : lyrics.content,
  'synced_data': lyrics.isSynced ? lyrics.content : null,
  'format': lyrics.format.name,
  'is_user_edited': lyrics.isUserEdited ? 1 : 0,
};

Lyrics _fromRow(Map<String, dynamic> row, {List<LyricLine> lines = const []}) {
  final isSynced = (row['is_synced'] as int? ?? 0) == 1;
  return Lyrics(
    id: row['id'] as int?,
    songId: row['track_id'] as String,
    content: (isSynced ? row['synced_data'] : row['plain_text']) as String? ?? '',
    format: LyricsFormat.values.firstWhere(
      (f) => f.name == row['format'],
      orElse: () => LyricsFormat.plain,
    ),
    isSynced: isSynced,
    source: LyricsSource.values.firstWhere(
      (s) => s.name == row['source'],
      orElse: () => LyricsSource.local,
    ),
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      row['date_fetched'] as int? ?? 0,
    ),
    isUserEdited: (row['is_user_edited'] as int? ?? 0) == 1,
    lines: lines,
  );
}

/// Persist and retrieve lyrics from [MudooDatabase] (SQLite + FTS5).
class LyricsRepository {
  final MudooDatabase _db;

  LyricsRepository({MudooDatabase? db}) : _db = db ?? MudooDatabase();

  // ── Write ─────────────────────────────────────────────────

  /// Save lyrics for [songId].
  /// If user-edited lyrics already exist, they are NEVER overwritten unless
  /// [forceOverwrite] is true (user action only).
  Future<int> save(Lyrics lyrics, {bool forceOverwrite = false}) async {
    final existing = await getForSong(lyrics.songId);
    if (existing != null && existing.isUserEdited && !forceOverwrite) {
      return existing.id!;
    }
    final db = await _db.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await db.insert('lyrics', {
      ..._toRow(lyrics),
      'date_fetched': now,
      'last_modified': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    // Persist synced lines
    if (lyrics.isSynced && lyrics.lines.isNotEmpty) {
      await _saveLyricLines(id, lyrics.lines);
    } else if (lyrics.format == LyricsFormat.lrc) {
      final parsed = parseLrc(lyrics.content, id);
      if (parsed.isNotEmpty) await _saveLyricLines(id, parsed);
    }

    return id;
  }

  Future<void> _saveLyricLines(int lyricsId, List<LyricLine> lines) async {
    final db = await _db.database;
    await db.delete(
      'lyric_lines',
      where: 'lyrics_id = ?',
      whereArgs: [lyricsId],
    );
    for (final line in lines) {
      await db.insert('lyric_lines', {
        'lyrics_id': lyricsId,
        'timestamp_ms': line.timestampMs,
        'text': line.text,
      });
    }
  }

  // ── Read ──────────────────────────────────────────────────

  /// Returns lyrics for a song with parsed lines attached.
  Future<Lyrics?> getForSong(String songId) async {
    final db = await _db.database;
    final rows = await db.query(
      'lyrics',
      where: 'track_id = ?',
      whereArgs: [songId],
    );
    if (rows.isEmpty) return null;
    final lyricsRow = rows.first;
    final lyricsId = lyricsRow['id'] as int;
    final lines = await _getLyricLines(lyricsId);
    return _fromRow(lyricsRow, lines: lines);
  }

  Future<List<LyricLine>> _getLyricLines(int lyricsId) async {
    final db = await _db.database;
    final rows = await db.query(
      'lyric_lines',
      where: 'lyrics_id = ?',
      whereArgs: [lyricsId],
      orderBy: 'timestamp_ms ASC',
    );
    return rows.map((r) => LyricLine.fromMap(r)).toList();
  }

  /// Full-text search across all stored lyrics. Returns matching song IDs.
  Future<List<String>> searchLyrics(String query) async {
    final rows = await _db.searchLyrics(query);
    return rows.map((r) => r['track_id'] as String).toList();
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
    );
    return rows.isNotEmpty;
  }
}

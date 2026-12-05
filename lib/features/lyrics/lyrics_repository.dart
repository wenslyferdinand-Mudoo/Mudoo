import '../../core_engine/storage/sqlite_helper.dart';
import 'lyrics_model.dart';

/// LRC timestamp pattern: [mm:ss.xx] or [mm:ss:xx]
final _lrcLinePattern = RegExp(r'^\[(\d+):(\d+)[.:]([\d]+)\]\s*(.*)$');

/// Parses raw LRC content into [LyricLine] list.
List<LyricLine> parseLrc(String content, int lyricsId) {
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

/// Persist and retrieve lyrics from SQLite.
class LyricsRepository {
  static const int _maxSearchLength = 256;
  static const int _maxSearchResults = 100;

  String? _safeFtsQuery(String query) {
    final value = query.trim();
    if (value.isEmpty || value.length > _maxSearchLength) return null;
    final tokens = value
        .split(RegExp(r'\\s+'))
        .where((token) => token.isNotEmpty)
        .map((token) => '"${token.replaceAll('"', '""')}"*')
        .toList(growable: false);
    return tokens.isEmpty ? null : tokens.join(' AND ');
  }

  String _escapeLike(String value) => value
      .replaceAll('\\\\', '\\\\\\\\')
      .replaceAll('%', '\\\\%')
      .replaceAll('_', '\\\\_');
  final SQLiteHelper _db;

  LyricsRepository({SQLiteHelper? db}) : _db = db ?? SQLiteHelper();

  // ── Write ─────────────────────────────────────────────────

  /// Save lyrics for [songId].
  /// If user-edited lyrics already exist, they are NEVER overwritten unless
  /// [forceOverwrite] is true (user action only).
  Future<int> save(Lyrics lyrics, {bool forceOverwrite = false}) async {
    final existing = await getForSong(lyrics.songId);
    if (existing != null && existing.isUserEdited && !forceOverwrite) {
      return existing.id!;
    }
    final id = await _db.insert('lyrics', lyrics.toMap());

    // Persist synced lines
    if (lyrics.isSynced && lyrics.lines.isNotEmpty) {
      await _saveLyricLines(id, lyrics.lines);
    } else if (lyrics.format == LyricsFormat.lrc) {
      final parsed = parseLrc(lyrics.content, id);
      if (parsed.isNotEmpty) await _saveLyricLines(id, parsed);
    }

    // Update FTS index
    await _db.execute(
      'INSERT OR REPLACE INTO lyrics_fts(song_id, content) VALUES(?, ?)',
      [lyrics.songId, lyrics.content],
    );
    return id;
  }

  Future<void> _saveLyricLines(int lyricsId, List<LyricLine> lines) async {
    await _db.delete(
      'lyric_lines',
      where: 'lyrics_id = ?',
      whereArgs: [lyricsId],
    );
    for (final line in lines) {
      await _db.insert('lyric_lines', {
        'lyrics_id': lyricsId,
        'timestamp_ms': line.timestampMs,
        'text': line.text,
      });
    }
  }

  // ── Read ──────────────────────────────────────────────────

  /// Returns lyrics for a song with parsed lines attached.
  Future<Lyrics?> getForSong(String songId) async {
    final rows = await _db.query(
      'lyrics',
      where: 'song_id = ?',
      whereArgs: [songId],
    );
    if (rows.isEmpty) return null;
    final lyricsRow = rows.first;
    final lyricsId = lyricsRow['id'] as int;
    final lines = await _getLyricLines(lyricsId);
    return Lyrics.fromMap(lyricsRow, lines: lines);
  }

  Future<List<LyricLine>> _getLyricLines(int lyricsId) async {
    final rows = await _db.query(
      'lyric_lines',
      where: 'lyrics_id = ?',
      whereArgs: [lyricsId],
      orderBy: 'timestamp_ms ASC',
    );
    return rows.map((r) => LyricLine.fromMap(r)).toList();
  }

  /// Full-text search across all stored lyrics.
  Future<List<String>> searchLyrics(String query) async {
    final ftsQuery = _safeFtsQuery(query);
    if (ftsQuery == null) return [];

    final db = await _db.database;
    try {
      final rows = await db.rawQuery(
        'SELECT song_id FROM lyrics_fts WHERE content MATCH ? LIMIT ?',
        [ftsQuery, _maxSearchResults],
      );
      return rows.map((r) => r['song_id'] as String).toSet().toList();
    } catch (_) {
      final searchTerm = '%${_escapeLike(query.trim())}%';
      final rows = await db.rawQuery(
        "SELECT song_id FROM lyrics_fts WHERE content LIKE ? ESCAPE '\\\\' LIMIT ?",
        [searchTerm, _maxSearchResults],
      );
      return rows.map((r) => r['song_id'] as String).toSet().toList();
    }
  }

  // ── Delete ────────────────────────────────────────────────

  Future<void> deleteForSong(String songId) async {
    await _db.delete('lyrics', where: 'song_id = ?', whereArgs: [songId]);
  }

  Future<bool> hasLyrics(String songId) async {
    final rows = await _db.query(
      'lyrics',
      where: 'song_id = ?',
      whereArgs: [songId],
    );
    return rows.isNotEmpty;
  }
}

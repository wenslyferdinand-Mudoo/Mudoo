import '../database/database_service.dart';
import '../../features/lyrics/lyrics_model.dart';
import '../../features/lyrics/lyrics_repository.dart';

/// =====================================================
/// LYRICS SERVICE
/// Central service for lyrics management
/// Supports both synced (LRC) and static lyrics
/// =====================================================

class LyricsService {
  static final LyricsService _instance = LyricsService._internal();
  factory LyricsService() => _instance;
  LyricsService._internal();

  final LyricsRepository _repo = LyricsRepository();

  // ── Lookup ─────────────────────────────────────────────────

  /// Get lyrics for [songId]. Returns null if not found.
  Future<Lyrics?> getLyrics(String songId) => _repo.getForSong(songId);

  /// Whether lyrics exist for [songId].
  Future<bool> hasLyrics(String songId) => _repo.hasLyrics(songId);

  // ── Save / Update ──────────────────────────────────────────

  /// Save plain-text lyrics for a track.
  Future<int> savePlainLyrics(String songId, String text) {
    return _repo.save(
      Lyrics(
        songId: songId,
        content: text,
        format: LyricsFormat.plain,
        isSynced: false,
        source: LyricsSource.local,
        createdAt: DateTime.now(),
      ),
    );
  }

  /// Save synced LRC lyrics for a track.
  Future<int> saveSyncedLyrics(String songId, String lrcContent) async {
    final parsed = parseLrc(lrcContent, 0);
    return _repo.save(
      Lyrics(
        songId: songId,
        content: lrcContent,
        format: LyricsFormat.lrc,
        isSynced: parsed.isNotEmpty,
        source: LyricsSource.local,
        createdAt: DateTime.now(),
        lines: parsed,
      ),
    );
  }

  /// Save user-edited lyrics. These are NEVER auto-overwritten.
  Future<int> saveUserEditedLyrics(String songId, String text) {
    return _repo.save(
      Lyrics(
        songId: songId,
        content: text,
        format: LyricsFormat.plain,
        isSynced: false,
        source: LyricsSource.userEdited,
        createdAt: DateTime.now(),
        isUserEdited: true,
      ),
      forceOverwrite: true,
    );
  }

  // ── Playback sync (karaoke) ────────────────────────────────

  /// Returns the active lyric line index at [positionMs].
  /// Returns -1 if no lyrics or no synced lines.
  Future<int> activeLineIndex(String songId, int positionMs) async {
    final lyrics = await _repo.getForSong(songId);
    if (lyrics == null) return -1;
    return lyrics.activeIndexAt(positionMs);
  }

  /// Returns the active lyric line text at [positionMs].
  Future<String?> activeLineText(String songId, int positionMs) async {
    final lyrics = await _repo.getForSong(songId);
    return lyrics?.activeLineAt(positionMs)?.text;
  }

  // ── Search ─────────────────────────────────────────────────

  /// Search lyrics content. Returns song IDs with matching lyrics.
  Future<List<String>> searchByLyrics(String query) =>
      _repo.searchLyrics(query);

  // ── Delete ─────────────────────────────────────────────────

  Future<void> deleteLyrics(String songId) => _repo.deleteForSong(songId);

  /// =====================================================
  /// UTILITIES
  /// =====================================================

  /// Convert plain text to LRC format with estimated timestamps
  String convertToLrc(String plainText, int durationSeconds) {
    final lines = plainText
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .toList();
    if (lines.isEmpty) return '';

    final interval = durationSeconds / lines.length;
    final lrcLines = <String>[];

    for (int i = 0; i < lines.length; i++) {
      final seconds = (i * interval).round();
      final minutes = seconds ~/ 60;
      final secs = seconds % 60;
      lrcLines.add(
        '[${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}.00]${lines[i]}',
      );
    }

    return lrcLines.join('\n');
  }

  /// Get all tracks with lyrics
  Future<List<String>> getTracksWithLyrics() async {
    final db = await MudooDatabase().database;
    final results = await db.query('lyrics', columns: ['song_id']);
    return results.map((r) => r['song_id'] as String).toList();
  }
}

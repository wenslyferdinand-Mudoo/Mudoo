import '../lyrics_model.dart';
import '../lyrics_repository.dart';

/// High-level lyrics service for the Mudoo player.
///
/// Provides:
///   - Lyrics lookup for any track (local → embedded → enriched)
///   - Synced playback line tracking (karaoke mode)
///   - Full-text lyrics search
///   - User edit persistence (never auto-overwrite)
class LyricsService {
  final LyricsRepository _repo;

  LyricsService({LyricsRepository? repo}) : _repo = repo ?? LyricsRepository();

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
}

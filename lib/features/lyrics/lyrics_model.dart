/// Format of lyrics content.
enum LyricsFormat { plain, lrc, srt }

/// Source of lyrics (for conflict resolution).
enum LyricsSource { embedded, local, enriched, userEdited }

/// A single time-stamped lyric line (LRC / SRT format).
class LyricLine {
  final int id;
  final int lyricsId;
  final int timestampMs;
  final String text;

  const LyricLine({
    required this.id,
    required this.lyricsId,
    required this.timestampMs,
    required this.text,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'lyrics_id': lyricsId,
    'timestamp_ms': timestampMs,
    'text': text,
  };

  factory LyricLine.fromMap(Map<String, dynamic> m) => LyricLine(
    id: m['id'] as int? ?? 0,
    lyricsId: m['lyrics_id'] as int? ?? 0,
    timestampMs: m['timestamp_ms'] as int,
    text: m['text'] as String,
  );
}

/// Complete lyrics for one track.
class Lyrics {
  final int? id;
  final String songId;
  final String content;      // Raw full lyrics text
  final LyricsFormat format;
  final bool isSynced;       // Has timestamps
  final LyricsSource source;
  final DateTime createdAt;
  final bool isUserEdited;   // Never auto-overwrite user edits
  final List<LyricLine> lines;   // Parsed lines (populated by engine)

  const Lyrics({
    this.id,
    required this.songId,
    required this.content,
    this.format = LyricsFormat.plain,
    this.isSynced = false,
    this.source = LyricsSource.local,
    required this.createdAt,
    this.isUserEdited = false,
    this.lines = const [],
  });

  bool get hasTimestamps => isSynced && lines.isNotEmpty;

  /// Returns the active lyric line for [positionMs] during playback.
  /// Reuses [activeIndexAt] to leverage O(log N) binary search lookup.
  LyricLine? activeLineAt(int positionMs) {
    final idx = activeIndexAt(positionMs);
    return idx >= 0 ? lines[idx] : null;
  }

  /// Index of the active line in [lines] at [positionMs].
  ///
  /// ⚡ Performance Optimization:
  /// Uses O(log N) binary search with O(1) boundary fast paths instead of
  /// O(N) linear scanning. Since this method is invoked on every playback
  /// position tick (~50-100ms via [activeLyricIndexProvider]), binary search
  /// eliminates CPU overhead and battery drain during active synced playback.
  int activeIndexAt(int positionMs) {
    if (lines.isEmpty) return -1;

    // Fast-path boundaries: before first lyric or at/beyond last lyric
    if (positionMs < lines.first.timestampMs) return -1;
    if (positionMs >= lines.last.timestampMs) return lines.length - 1;

    int low = 0;
    int high = lines.length - 1;
    int result = -1;

    while (low <= high) {
      final mid = low + ((high - low) >> 1);
      if (lines[mid].timestampMs <= positionMs) {
        result = mid; // Candidate match; search right for latest active line
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return result;
  }

  Map<String, dynamic> toMap() => {
    'song_id': songId,
    'content': content,
    'format': format.name,
    'is_synced': isSynced ? 1 : 0,
    'source': source.name,
    'created_at': createdAt.millisecondsSinceEpoch,
    'is_user_edited': isUserEdited ? 1 : 0,
  };

  factory Lyrics.fromMap(Map<String, dynamic> m, {List<LyricLine> lines = const []}) =>
      Lyrics(
        id: m['id'] as int?,
        songId: m['song_id'] as String,
        content: m['content'] as String,
        format: LyricsFormat.values.firstWhere(
          (f) => f.name == m['format'],
          orElse: () => LyricsFormat.plain,
        ),
        isSynced: (m['is_synced'] as int? ?? 0) == 1,
        source: LyricsSource.values.firstWhere(
          (s) => s.name == m['source'],
          orElse: () => LyricsSource.local,
        ),
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        isUserEdited: (m['is_user_edited'] as int? ?? 0) == 1,
        lines: lines,
      );

  Lyrics copyWith({
    String? content,
    LyricsFormat? format,
    bool? isSynced,
    LyricsSource? source,
    bool? isUserEdited,
    List<LyricLine>? lines,
  }) => Lyrics(
    id: id,
    songId: songId,
    content: content ?? this.content,
    format: format ?? this.format,
    isSynced: isSynced ?? this.isSynced,
    source: source ?? this.source,
    createdAt: createdAt,
    isUserEdited: isUserEdited ?? this.isUserEdited,
    lines: lines ?? this.lines,
  );
}

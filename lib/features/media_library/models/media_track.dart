/// Media content type for the Mudoo library intelligence scanner.
enum MediaType { music, podcast, audiobook, unknown }

/// Indexing status for a media track.
enum IndexStatus { unindexed, indexing, indexed, failed }

/// Extended media track model for the Local Media Library Intelligence feature.
///
/// Wraps all metadata needed by the background indexing service,
/// hash-based duplicate detection, and FTS search index.
/// This is distinct from [AudioTrack] — it represents a scanned file
/// before or during library classification.
class MediaTrack {
  final String id;
  final String path;
  final String? title;
  final String? artist;
  final String? album;
  final String? albumArtist;
  final String? genre;
  final String? composer;
  final int? year;
  final int durationMs;
  final int? trackNumber;
  final int? discNumber;
  final int? bitrate;
  final int? sampleRate;
  final int fileSizeBytes;
  final String fileExtension;
  final String? mimeType;
  final DateTime lastModified;
  final DateTime indexedAt;

  // ── Classification ─────────────────────────────────────────
  final MediaType mediaType;
  final IndexStatus indexStatus;

  // ── Duplicate detection ────────────────────────────────────
  final String fileHash; // FNV-1a 32-bit of file bytes
  final String? contentHash; // FNV of audio content (excludes tags)
  final String? fingerprint; // FFT constellation map data

  // ── Embedded metadata flags ────────────────────────────────
  final bool hasEmbeddedArt;
  final bool hasEmbeddedLyrics;
  final bool isMetadataComplete;

  // ── User edit tracking ─────────────────────────────────────
  final bool hasUserEdits;
  final String? artworkPath;
  final int playCount;

  const MediaTrack({
    required this.id,
    required this.path,
    this.title,
    this.artist,
    this.album,
    this.albumArtist,
    this.genre,
    this.composer,
    this.year,
    required this.durationMs,
    this.trackNumber,
    this.discNumber,
    this.bitrate,
    this.sampleRate,
    required this.fileSizeBytes,
    required this.fileExtension,
    this.mimeType,
    required this.lastModified,
    required this.indexedAt,
    this.mediaType = MediaType.music,
    this.indexStatus = IndexStatus.unindexed,
    required this.fileHash,
    this.contentHash,
    this.fingerprint,
    this.hasEmbeddedArt = false,
    this.hasEmbeddedLyrics = false,
    this.isMetadataComplete = false,
    this.hasUserEdits = false,
    this.artworkPath,
    this.playCount = 0,
  });

  /// Display title — fallback to filename if no title tag.
  String get displayTitle => title ?? path.split('/').last.split('.').first;

  /// Display artist — fallback.
  String get displayArtist => artist ?? 'Unknown Artist';

  /// Display album — fallback.
  String get displayAlbum => album ?? 'Unknown Album';

  /// Formatted duration "m:ss" or "h:mm:ss".
  String get formattedDuration {
    final d = Duration(milliseconds: durationMs);
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  /// File size in human-readable format.
  String get formattedFileSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Supported audio extensions.
  static const supportedExtensions = {
    '.mp3',
    '.m4a',
    '.wav',
    '.aac',
    '.flac',
    '.ogg',
    '.opus',
    '.wma',
    '.aiff',
  };

  /// Whether the file extension is a supported audio format.
  static bool isSupportedFormat(String path) {
    final ext = path.contains('.')
        ? '.${path.split('.').last.toLowerCase()}'
        : '';
    return supportedExtensions.contains(ext);
  }

  // ── Serialization ──────────────────────────────────────────

  Map<String, dynamic> toMap() => {
    'id': id,
    'path': path,
    'title': title,
    'artist': artist,
    'album': album,
    'album_artist': albumArtist,
    'genre': genre,
    'composer': composer,
    'year': year,
    'duration_ms': durationMs,
    'track_number': trackNumber,
    'disc_number': discNumber,
    'bitrate': bitrate,
    'sample_rate': sampleRate,
    'file_size_bytes': fileSizeBytes,
    'file_extension': fileExtension,
    'mime_type': mimeType,
    'last_modified': lastModified.millisecondsSinceEpoch,
    'indexed_at': indexedAt.millisecondsSinceEpoch,
    'media_type': mediaType.name,
    'index_status': indexStatus.name,
    'file_hash': fileHash,
    'content_hash': contentHash,
    'fingerprint': fingerprint,
    'has_embedded_art': hasEmbeddedArt ? 1 : 0,
    'has_embedded_lyrics': hasEmbeddedLyrics ? 1 : 0,
    'is_metadata_complete': isMetadataComplete ? 1 : 0,
    'has_user_edits': hasUserEdits ? 1 : 0,
    'artwork_path': artworkPath,
    'play_count': playCount,
  };

  factory MediaTrack.fromMap(Map<String, dynamic> m) => MediaTrack(
    id: m['id'] as String,
    path: m['path'] as String,
    title: m['title'] as String?,
    artist: m['artist'] as String?,
    album: m['album'] as String?,
    albumArtist: m['album_artist'] as String?,
    genre: m['genre'] as String?,
    composer: m['composer'] as String?,
    year: m['year'] as int?,
    durationMs: m['duration_ms'] as int? ?? 0,
    trackNumber: m['track_number'] as int?,
    discNumber: m['disc_number'] as int?,
    bitrate: m['bitrate'] as int?,
    sampleRate: m['sample_rate'] as int?,
    fileSizeBytes: m['file_size_bytes'] as int? ?? 0,
    fileExtension: m['file_extension'] as String? ?? '',
    mimeType: m['mime_type'] as String?,
    lastModified: DateTime.fromMillisecondsSinceEpoch(
      m['last_modified'] as int? ?? 0,
    ),
    indexedAt: DateTime.fromMillisecondsSinceEpoch(
      m['indexed_at'] as int? ?? 0,
    ),
    mediaType: MediaType.values.firstWhere(
      (t) => t.name == m['media_type'],
      orElse: () => MediaType.unknown,
    ),
    indexStatus: IndexStatus.values.firstWhere(
      (s) => s.name == m['index_status'],
      orElse: () => IndexStatus.unindexed,
    ),
    fileHash: m['file_hash'] as String? ?? '',
    contentHash: m['content_hash'] as String?,
    fingerprint: m['fingerprint'] as String?,
    hasEmbeddedArt: (m['has_embedded_art'] as int? ?? 0) == 1,
    hasEmbeddedLyrics: (m['has_embedded_lyrics'] as int? ?? 0) == 1,
    isMetadataComplete: (m['is_metadata_complete'] as int? ?? 0) == 1,
    hasUserEdits: (m['has_user_edits'] as int? ?? 0) == 1,
    artworkPath: m['artwork_path'] as String?,
    playCount: m['play_count'] as int? ?? 0,
  );

  MediaTrack copyWith({
    String? title,
    String? artist,
    String? album,
    String? genre,
    int? year,
    MediaType? mediaType,
    IndexStatus? indexStatus,
    String? contentHash,
    String? fingerprint,
    bool? hasEmbeddedArt,
    bool? hasEmbeddedLyrics,
    bool? isMetadataComplete,
    bool? hasUserEdits,
    String? artworkPath,
    int? playCount,
  }) => MediaTrack(
    id: id,
    path: path,
    title: title ?? this.title,
    artist: artist ?? this.artist,
    album: album ?? this.album,
    albumArtist: albumArtist,
    genre: genre ?? this.genre,
    composer: composer,
    year: year ?? this.year,
    durationMs: durationMs,
    trackNumber: trackNumber,
    discNumber: discNumber,
    bitrate: bitrate,
    sampleRate: sampleRate,
    fileSizeBytes: fileSizeBytes,
    fileExtension: fileExtension,
    mimeType: mimeType,
    lastModified: lastModified,
    indexedAt: indexedAt,
    mediaType: mediaType ?? this.mediaType,
    indexStatus: indexStatus ?? this.indexStatus,
    fileHash: fileHash,
    contentHash: contentHash ?? this.contentHash,
    fingerprint: fingerprint ?? this.fingerprint,
    hasEmbeddedArt: hasEmbeddedArt ?? this.hasEmbeddedArt,
    hasEmbeddedLyrics: hasEmbeddedLyrics ?? this.hasEmbeddedLyrics,
    isMetadataComplete: isMetadataComplete ?? this.isMetadataComplete,
    hasUserEdits: hasUserEdits ?? this.hasUserEdits,
    artworkPath: artworkPath ?? this.artworkPath,
    playCount: playCount ?? this.playCount,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is MediaTrack && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'MediaTrack($displayTitle by $displayArtist)';
}

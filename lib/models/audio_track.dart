// cspell:disable
import 'track_entity.dart';

class AudioTrack {
  final String id;
  final String path;
  final String title;
  final String artist;
  final String album;
  final String? albumArtist;
  final int durationMs;
  final int? trackNumber;
  final int? trackTotal;
  final int? year;
  final String? genre;
  final String? composer;
  final String? comment;
  final String? lyrics;
  final int? bitrate;
  final int? sampleRate;
  final int? fileSize;
  final DateTime? lastModified;
  final String? albumArtPath;
  final String? language;
  final double? languageConfidence;
  final String? country;
  final bool hasEmbeddedArt;

  AudioTrack({
    required this.id, required this.path, required this.title,
    this.artist = 'Unknown Artist', this.album = 'Unknown Album', this.albumArtist,
    required this.durationMs, this.trackNumber, this.trackTotal, this.year,
    this.genre, this.composer, this.comment, this.lyrics, this.bitrate,
    this.sampleRate, this.fileSize, this.lastModified, this.albumArtPath,
    this.language, this.languageConfidence, this.country, this.hasEmbeddedArt = false,
  });

  String get displayTitle => (title.isNotEmpty && title != 'Unknown Title') ? title : path.split('/').last.split('\\').last.split('.').first;

  String get extension => path.split('.').last.toLowerCase();

  String get formattedDuration {
    final s = (durationMs / 1000).floor();
    final m = (s / 60).floor();
    final rs = s % 60;
    return '$m:${rs.toString().padLeft(2, "0")}';
  }

  static String generateId(String path) => path.hashCode.toString();

  Map<String, dynamic> toMap() => {
    'id': id, 'path': path, 'title': title, 'artist': artist, 'album': album,
    'albumArtist': albumArtist, 'durationMs': durationMs, 'trackNumber': trackNumber,
    'trackTotal': trackTotal, 'year': year, 'genre': genre, 'composer': composer,
    'comment': comment, 'lyrics': lyrics, 'bitrate': bitrate, 'sampleRate': sampleRate,
    'fileSize': fileSize, 'lastModified': lastModified?.millisecondsSinceEpoch,
    'albumArtPath': albumArtPath, 'language': language, 'languageConfidence': languageConfidence,
    'country': country, 'hasEmbeddedArt': hasEmbeddedArt,
  };

  factory AudioTrack.fromMap(Map<String, dynamic> map) => AudioTrack(
    id: map['id'] as String? ?? '',
    path: map['path'] as String? ?? '',
    title: map['title'] as String? ?? 'Unknown Title',
    artist: map['artist'] as String? ?? 'Unknown Artist',
    album: map['album'] as String? ?? 'Unknown Album',
    albumArtist: map['albumArtist'] as String?,
    durationMs: map['durationMs'] as int? ?? (map['duration_ms'] as int? ?? 0),
    trackNumber: map['trackNumber'] as int?,
    trackTotal: map['trackTotal'] as int?,
    year: map['year'] as int?,
    genre: map['genre'] as String?,
    composer: map['composer'] as String?,
    comment: map['comment'] as String?,
    lyrics: map['lyrics'] as String?,
    bitrate: map['bitrate'] as int?,
    sampleRate: map['sampleRate'] as int?,
    fileSize: map['fileSize'] as int?,
    lastModified: map['lastModified'] != null ? DateTime.fromMillisecondsSinceEpoch(map['lastModified'] as int) : null,
    albumArtPath: map['albumArtPath'] as String? ?? map['cover_art_path'] as String?,
    language: map['language'] as String?,
    languageConfidence: (map['languageConfidence'] as num? ?? map['language_confidence'] as num?)?.toDouble(),
    country: map['country'] as String?,
    hasEmbeddedArt: (map['hasEmbeddedArt'] as bool? ?? (map['has_embedded_art'] as int? ?? 0) == 1),
  );

  factory AudioTrack.fromTrackEntity(TrackEntity entity) => AudioTrack(
    id: entity.id, path: entity.path, title: entity.title, artist: entity.artist,
    album: entity.album, durationMs: entity.duration.inMilliseconds, genre: entity.genre,
    year: entity.year, trackNumber: entity.trackNumber, albumArtPath: entity.coverPath,
  );

  TrackEntity toTrackEntity() => TrackEntity(
    id: id, path: path, title: title, artist: artist, album: album,
    duration: Duration(milliseconds: durationMs), genre: genre, year: year,
    trackNumber: trackNumber, coverPath: albumArtPath,
  );
}

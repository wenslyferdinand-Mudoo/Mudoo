// cspell:disable
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
import 'dart:convert';

/// Modèle représentant une piste audio avec ses métadonnées
///
/// Supporte les formats : .mp3, .m4a, .wav, .aac, .flac
/// Compatible Android et iOS uniquement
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
  final bool hasUserEdits;
  final String? fileHash;
  final String? contentHash;

  /// Formats supportés
  static const List<String> supportedFormats = [
    '.mp3',
    '.m4a',
    '.wav',
    '.aac',
    '.flac',
    '.ogg',
    '.opus',
  ];

  AudioTrack({
    required this.id,
    required this.path,
    required this.title,
    this.artist = 'Unknown Artist',
    this.album = 'Unknown Album',
    this.albumArtist,
    required this.durationMs,
    this.trackNumber,
    this.trackTotal,
    this.year,
    this.genre,
    this.composer,
    this.comment,
    this.lyrics,
    this.bitrate,
    this.sampleRate,
    this.fileSize,
    this.lastModified,
    this.albumArtPath,
    this.language,
    this.languageConfidence,
    this.country,
    this.hasEmbeddedArt = false,
    this.hasUserEdits = false,
    this.fileHash,
    this.contentHash,
  });

  /// Créer un ID unique basé sur le chemin
  static String generateId(String path) {
    return path.hashCode.toString();
  }

  /// Vérifier si un fichier est d'un format supporté
  static bool isSupportedFormat(String filePath) {
    final lowerPath = filePath.toLowerCase();
    return supportedFormats.any((format) => lowerPath.endsWith(format));
  }

  /// Durée formatée (mm:ss ou hh:mm:ss)
  String get formattedDuration {
    final seconds = (durationMs / 1000).floor();
    final minutes = (seconds / 60).floor();
    final hours = (minutes / 60).floor();
    final remainingMinutes = minutes % 60;
    final remainingSeconds = seconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${remainingMinutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
    }
    return '${remainingMinutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  /// Titre affichable (utilise le nom de fichier si pas de titre)
  String get displayTitle {
    if (title.isNotEmpty && title != 'Unknown Title') {
      return title;
    }
    // Extraire le nom de fichier sans extension
    final fileName = path.split('/').last.split('\\').last;
    return fileName.substring(
      0,
      fileName.lastIndexOf('.') == -1
          ? fileName.length
          : fileName.lastIndexOf('.'),
    );
  }

  /// Vérifie que le modèle est exploitable
  bool get isValid => id.isNotEmpty && path.isNotEmpty && durationMs > 0;

  /// Taille du fichier formatée (KB / MB)
  String get fileSizeFormatted {
    if (fileSize == null || fileSize! <= 0) return '—';
    if (fileSize! < 1024 * 1024) {
      return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Extension du fichier (ex: ".mp3")
  String get extension {
    final dot = path.lastIndexOf('.');
    return dot != -1 ? path.substring(dot).toLowerCase() : '';
  }

  /// Convertir en Map pour stockage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'path': path,
      'title': title,
      'artist': artist,
      'album': album,
      'album_artist': albumArtist,
      'duration_ms': durationMs,
      'track_number': trackNumber,
      'track_total': trackTotal,
      'year': year,
      'genre': genre,
      'composer': composer,
      'comment': comment,
      'lyrics': lyrics,
      'bitrate': bitrate,
      'sample_rate': sampleRate,
      'file_size': fileSize,
      'last_modified': lastModified?.millisecondsSinceEpoch,
      'cover_art_path': albumArtPath,
      'language': language,
      'language_confidence': languageConfidence,
      'country': country,
      'has_embedded_art': hasEmbeddedArt ? 1 : 0,
      'has_user_edits': hasUserEdits ? 1 : 0,
      'file_hash': fileHash,
      'content_hash': contentHash,
    };
  }

  /// Créer à partir d'un Map
  factory AudioTrack.fromMap(Map<String, dynamic> map) {
    return AudioTrack(
      id: (map['id'] as String?) ?? generateId(map['path'] as String? ?? ''),
      path: map['path'] as String? ?? '',
      title: map['title'] as String? ?? 'Unknown Title',
      artist: map['artist'] as String? ?? 'Unknown Artist',
      album: map['album'] as String? ?? 'Unknown Album',
      albumArtist: map['album_artist'] as String?,
      durationMs: map['duration_ms'] as int? ?? 0,
      trackNumber: map['track_number'] as int?,
      trackTotal: map['track_total'] as int?,
      year: map['year'] as int?,
      genre: map['genre'] as String?,
      composer: map['composer'] as String?,
      comment: map['comment'] as String?,
      lyrics: map['lyrics'] as String?,
      bitrate: map['bitrate'] as int?,
      sampleRate: map['sample_rate'] as int?,
      fileSize: map['file_size'] as int?,
      lastModified: map['last_modified'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['last_modified'] as int)
          : null,
      albumArtPath: map['cover_art_path'] as String?,
      language: map['language'] as String?,
      languageConfidence: (map['language_confidence'] as num?)?.toDouble(),
      country: map['country'] as String?,
      hasEmbeddedArt: (map['has_embedded_art'] as int? ?? 0) == 1,
      hasUserEdits: (map['has_user_edits'] as int? ?? 0) == 1,
      fileHash: map['file_hash'] as String?,
      contentHash: map['content_hash'] as String?,
    );
  }

  /// Convertir en JSON
  String toJson() => jsonEncode(toMap());

  /// Créer à partir de JSON
  factory AudioTrack.fromJson(String json) {
    return AudioTrack.fromMap(jsonDecode(json) as Map<String, dynamic>);
  }

  /// Copier avec modifications
  AudioTrack copyWith({
    String? id,
    String? path,
    String? title,
    String? artist,
    String? album,
    String? albumArtist,
    int? durationMs,
    int? trackNumber,
    int? trackTotal,
    int? year,
    String? genre,
    String? composer,
    String? comment,
    String? lyrics,
    int? bitrate,
    int? sampleRate,
    int? fileSize,
    DateTime? lastModified,
    String? albumArtPath,
    String? language,
    double? languageConfidence,
    String? country,
    bool? hasEmbeddedArt,
    bool? hasUserEdits,
    String? fileHash,
    String? contentHash,
  }) {
    return AudioTrack(
      id: id ?? this.id,
      path: path ?? this.path,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      albumArtist: albumArtist ?? this.albumArtist,
      durationMs: durationMs ?? this.durationMs,
      trackNumber: trackNumber ?? this.trackNumber,
      trackTotal: trackTotal ?? this.trackTotal,
      year: year ?? this.year,
      genre: genre ?? this.genre,
      composer: composer ?? this.composer,
      comment: comment ?? this.comment,
      lyrics: lyrics ?? this.lyrics,
      bitrate: bitrate ?? this.bitrate,
      sampleRate: sampleRate ?? this.sampleRate,
      fileSize: fileSize ?? this.fileSize,
      lastModified: lastModified ?? this.lastModified,
      albumArtPath: albumArtPath ?? this.albumArtPath,
      language: language ?? this.language,
      languageConfidence: languageConfidence ?? this.languageConfidence,
      country: country ?? this.country,
      hasEmbeddedArt: hasEmbeddedArt ?? this.hasEmbeddedArt,
      hasUserEdits: hasUserEdits ?? this.hasUserEdits,
      fileHash: fileHash ?? this.fileHash,
      contentHash: contentHash ?? this.contentHash,
    );
  }

  @override
  String toString() {
    return 'AudioTrack(id: $id, title: $displayTitle, artist: $artist, duration: $formattedDuration)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AudioTrack && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

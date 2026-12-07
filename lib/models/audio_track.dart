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

  /// Titre affichable pré-calculé pour la performance
  final String displayTitle;

  /// Champs en minuscules pour la performance de recherche/catégorisation
  final String titleLower;
  final String artistLower;
  final String albumLower;
  final String genreLower;

  /// Chaîne de recherche normalisée (minuscule) pré-calculée
  final String searchString;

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
  })  : displayTitle = _computeDisplayTitle(title, path),
        titleLower = title.toLowerCase(),
        artistLower = artist.toLowerCase(),
        albumLower = album.toLowerCase(),
        genreLower = (genre ?? '').toLowerCase(),
        searchString =
            _computeSearchString(title, artist, album, genre, path);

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

  /// Normalise uniquement le libellé destiné à l'interface.
  /// Les champs [title] et [path] restent inchangés pour la persistance.
  static String _normalizeDisplayTitle(String value) {
    var normalized = value.trim();
    const audioExtensions = [
      '.mp3',
      '.m4a',
      '.aac',
      '.flac',
      '.wav',
      '.ogg',
      '.opus',
      '.wma',
    ];

    for (final extension in audioExtensions) {
      if (normalized.toLowerCase().endsWith(extension)) {
        normalized = normalized.substring(
          0,
          normalized.length - extension.length,
        );
        break;
      }
    }

    if ('_'.allMatches(normalized).length >= 2) {
      normalized = normalized.replaceAll(RegExp(r'_+'), ' ');
    }
    return normalized.replaceAll(RegExp(r'\\s+'), ' ').trim();
  }

  /// Calcule le titre affichable (interne).
  static String _computeDisplayTitle(String title, String path) {
    final sourceTitle = title.isNotEmpty && title != 'Unknown Title'
        ? title
        : path.split('/').last.split('\\').last;
    return _normalizeDisplayTitle(sourceTitle);
  }

  /// Calcule la chaîne de recherche normalisée (interne)
  static String _computeSearchString(
    String title,
    String artist,
    String album,
    String? genre,
    String path,
  ) {
    final dTitle = _computeDisplayTitle(title, path);
    return '$dTitle $artist $album ${genre ?? ''}'.toLowerCase();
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
      'albumArtist': albumArtist,
      'durationMs': durationMs,
      'trackNumber': trackNumber,
      'trackTotal': trackTotal,
      'year': year,
      'genre': genre,
      'composer': composer,
      'comment': comment,
      'lyrics': lyrics,
      'bitrate': bitrate,
      'sampleRate': sampleRate,
      'fileSize': fileSize,
      'lastModified': lastModified?.millisecondsSinceEpoch,
      'albumArtPath': albumArtPath,
      'language': language,
      'languageConfidence': languageConfidence,
      'country': country,
      'hasEmbeddedArt': hasEmbeddedArt,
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
      albumArtist: map['albumArtist'] as String?,
      durationMs: map['durationMs'] as int? ?? 0,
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
      lastModified: map['lastModified'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastModified'] as int)
          : null,
      albumArtPath: map['albumArtPath'] as String?,
      language: map['language'] as String?,
      languageConfidence: map['languageConfidence'] as double?,
      country: map['country'] as String?,
      hasEmbeddedArt: map['hasEmbeddedArt'] as bool? ?? false,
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

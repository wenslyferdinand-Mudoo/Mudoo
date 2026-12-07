// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
// =====================================================
// TRACK ENTITY - Comprehensive Audio Metadata Model
// Mudoo Architecture
// =====================================================

import 'audio_track.dart';

/// Rich metadata model supporting:
/// - Basic identification (title, artist, album)
/// - Technical specs (bitrate, sample rate, format)
/// - Musical attributes (BPM, key, genre)
/// - Extended metadata (credits, artist bio, lyrics)
/// - Media assets (cover art, waveform data)
/// - Temporal data (duration, year, added date)
///
/// Converts filename-like separators into readable spacing without changing
/// the persisted metadata. Only titles with multiple underscores are treated
/// as filename-style labels; ordinary titles are preserved.
String _normalizeDisplayTitle(String value) {
  final withoutExtension = value.trim().replaceFirst(
    RegExp(r'\.(mp3|m4a|aac|flac|wav|ogg|opus|wma)
  /// ---------------- CORE IDENTIFICATION ----------------
  final String id;
  final String path;
  final String title;
  final String artist;
  final String album;
  final String? albumArtist;

  /// ---------------- TEMPORAL DATA ----------------
  final Duration duration;
  final int? year;
  final DateTime? lastModified;
  final DateTime? dateAdded;

  /// ---------------- TRACK POSITIONING ----------------
  final int? trackNumber;
  final int? trackTotal;
  final int? discNumber;
  final int? discTotal;

  /// ---------------- MUSICAL ATTRIBUTES ----------------
  final String? genre;
  final String? composer;
  final String? lyricist;
  final String? conductor;
  final String? orchestra;
  final String? key;
  final double? bpm;

  /// ---------------- TECHNICAL SPECS ----------------
  final String? format;
  final String? codec;
  final int? bitrate;
  final int? sampleRate;
  final int? channels;
  final int? fileSize;

  /// ---------------- MEDIA ASSETS ----------------
  final String? coverUrl;
  final String? coverPath;
  final String? thumbnailUrl;
  final bool hasEmbeddedArt;
  final List<double>? waveformData;
  final List<double>? spectrumData;

  /// ---------------- EXTENDED METADATA ----------------
  final String? lyrics;
  final String? comments;
  final String? description;
  final String? copyright;
  final String? publisher;
  final String? isrc;
  final String? upc;
  final String? label;
  final String? catalogNumber;

  /// ---------------- ARTIST INFO ----------------
  final String? artistBio;
  final List<String>? artistTags;
  final String? artistCountry;
  final int? artistFormedYear;
  final List<String>? credits;
  final List<String>? featuring;
  final List<String>? producers;
  final List<String>? writers;

  /// ---------------- PLAYBACK STATE ----------------
  final double? playCount;
  final DateTime? lastPlayed;
  final double? rating;
  final bool isFavorite;
  final bool isExplicit;

  /// ---------------- SOURCE INFO ----------------
  final String? source;
  final String? playlistId;
  final String? albumId;
  final String? artistId;

  const TrackEntity({
    required this.id,
    required this.path,
    required this.title,
    required this.artist,
    required this.album,
    this.albumArtist,
    required this.duration,
    this.year,
    this.lastModified,
    this.dateAdded,
    this.trackNumber,
    this.trackTotal,
    this.discNumber,
    this.discTotal,
    this.genre,
    this.composer,
    this.lyricist,
    this.conductor,
    this.orchestra,
    this.key,
    this.bpm,
    this.format,
    this.codec,
    this.bitrate,
    this.sampleRate,
    this.channels,
    this.fileSize,
    this.coverUrl,
    this.coverPath,
    this.thumbnailUrl,
    this.hasEmbeddedArt = false,
    this.waveformData,
    this.spectrumData,
    this.lyrics,
    this.comments,
    this.description,
    this.copyright,
    this.publisher,
    this.isrc,
    this.upc,
    this.label,
    this.catalogNumber,
    this.artistBio,
    this.artistTags,
    this.artistCountry,
    this.artistFormedYear,
    this.credits,
    this.featuring,
    this.producers,
    this.writers,
    this.playCount,
    this.lastPlayed,
    this.rating,
    this.isFavorite = false,
    this.isExplicit = false,
    this.source,
    this.playlistId,
    this.albumId,
    this.artistId,
  });

  /// ---------------- COMPUTED PROPERTIES ----------------

  /// Display title (falls back to a readable filename if metadata is empty).
  ///
  /// This is presentation-only: the original [title] and [path] remain intact.
  String get displayTitle {
    final sourceTitle = title.isNotEmpty && title != 'Unknown Title'
        ? title
        : path.split('/').last.split('\\').last;
    return _normalizeDisplayTitle(sourceTitle);
  }

  /// Display artist (never empty)
  String get displayArtist => artist.isNotEmpty ? artist : 'Unknown Artist';

  /// Display album (never empty)
  String get displayAlbum => album.isNotEmpty ? album : 'Unknown Album';

  /// Formatted duration (mm:ss or hh:mm:ss)
  String get formattedDuration {
    final seconds = duration.inSeconds;
    final minutes = duration.inMinutes.remainder(60);
    final hours = duration.inHours;

    final m = minutes.toString().padLeft(2, '0');
    final s = seconds.remainder(60).toString().padLeft(2, '0');

    if (hours > 0) {
      final h = hours.toString().padLeft(2, '0');
      return '$h:$m:$s';
    }
    return '$m:$s';
  }

  /// Formatted file size
  String get formattedFileSize {
    if (fileSize == null || fileSize! <= 0) return '';

    if (fileSize! < 1024 * 1024) {
      return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Formatted bitrate
  String get formattedBitrate {
    if (bitrate == null || bitrate! <= 0) return '';
    return '${(bitrate! / 1000).toStringAsFixed(0)} kbps';
  }

  /// File extension
  String get fileExtension {
    final dot = path.lastIndexOf('.');
    return dot > 0 ? path.substring(dot).toLowerCase() : '';
  }

  /// Quality label (e.g., "320kbps MP3", "FLAC Lossless")
  String get qualityLabel {
    final buffer = StringBuffer();

    if (bitrate != null && bitrate! > 0) {
      buffer.write('${(bitrate! / 1000).round()}kbps ');
    }

    if (format != null && format!.isNotEmpty) {
      buffer.write(format!.toUpperCase());
    } else {
      buffer.write(fileExtension.toUpperCase().replaceFirst('.', ''));
    }

    if (sampleRate != null && sampleRate! >= 44100) {
      buffer.write(' ${(sampleRate! / 1000).round()}kHz');
    }

    return buffer.toString().trim();
  }

  /// Full artist display with featured artists
  String get fullArtistDisplay {
    final buffer = StringBuffer(displayArtist);
    if (featuring != null && featuring!.isNotEmpty) {
      buffer.write(' ft. ${featuring!.join(', ')}');
    }
    return buffer.toString();
  }

  /// Searchable text (for search functionality)
  String get searchableText {
    return [
      title,
      artist,
      album,
      albumArtist,
      genre,
      composer,
      label,
      ...(artistTags ?? []),
    ].where((s) => s != null && s.isNotEmpty).join(' ').toLowerCase();
  }

  /// ---------------- CONVERSION METHODS ----------------

  /// Convert to Map for storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'path': path,
      'title': title,
      'artist': artist,
      'album': album,
      'albumArtist': albumArtist,
      'durationMs': duration.inMilliseconds,
      'year': year,
      'lastModified': lastModified?.millisecondsSinceEpoch,
      'dateAdded': dateAdded?.millisecondsSinceEpoch,
      'trackNumber': trackNumber,
      'trackTotal': trackTotal,
      'discNumber': discNumber,
      'discTotal': discTotal,
      'genre': genre,
      'composer': composer,
      'lyricist': lyricist,
      'conductor': conductor,
      'orchestra': orchestra,
      'key': key,
      'bpm': bpm,
      'format': format,
      'codec': codec,
      'bitrate': bitrate,
      'sampleRate': sampleRate,
      'channels': channels,
      'fileSize': fileSize,
      'coverUrl': coverUrl,
      'coverPath': coverPath,
      'thumbnailUrl': thumbnailUrl,
      'hasEmbeddedArt': hasEmbeddedArt,
      'waveformData': waveformData,
      'spectrumData': spectrumData,
      'lyrics': lyrics,
      'comments': comments,
      'description': description,
      'copyright': copyright,
      'publisher': publisher,
      'isrc': isrc,
      'upc': upc,
      'label': label,
      'catalogNumber': catalogNumber,
      'artistBio': artistBio,
      'artistTags': artistTags,
      'artistCountry': artistCountry,
      'artistFormedYear': artistFormedYear,
      'credits': credits,
      'featuring': featuring,
      'producers': producers,
      'writers': writers,
      'playCount': playCount,
      'lastPlayed': lastPlayed?.millisecondsSinceEpoch,
      'rating': rating,
      'isFavorite': isFavorite,
      'isExplicit': isExplicit,
      'source': source,
      'playlistId': playlistId,
      'albumId': albumId,
      'artistId': artistId,
    };
  }

  /// Create from Map
  factory TrackEntity.fromMap(Map<String, dynamic> map) {
    return TrackEntity(
      id: map['id'] as String? ?? '',
      path: map['path'] as String? ?? '',
      title: map['title'] as String? ?? 'Unknown Title',
      artist: map['artist'] as String? ?? 'Unknown Artist',
      album: map['album'] as String? ?? 'Unknown Album',
      albumArtist: map['albumArtist'] as String?,
      duration: Duration(milliseconds: map['durationMs'] as int? ?? 0),
      year: map['year'] as int?,
      lastModified: map['lastModified'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastModified'] as int)
          : null,
      dateAdded: map['dateAdded'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['dateAdded'] as int)
          : null,
      trackNumber: map['trackNumber'] as int?,
      trackTotal: map['trackTotal'] as int?,
      discNumber: map['discNumber'] as int?,
      discTotal: map['discTotal'] as int?,
      genre: map['genre'] as String?,
      composer: map['composer'] as String?,
      lyricist: map['lyricist'] as String?,
      conductor: map['conductor'] as String?,
      orchestra: map['orchestra'] as String?,
      key: map['key'] as String?,
      bpm: (map['bpm'] as num?)?.toDouble(),
      format: map['format'] as String?,
      codec: map['codec'] as String?,
      bitrate: map['bitrate'] as int?,
      sampleRate: map['sampleRate'] as int?,
      channels: map['channels'] as int?,
      fileSize: map['fileSize'] as int?,
      coverUrl: map['coverUrl'] as String?,
      coverPath: map['coverPath'] as String?,
      thumbnailUrl: map['thumbnailUrl'] as String?,
      hasEmbeddedArt: map['hasEmbeddedArt'] as bool? ?? false,
      waveformData: (map['waveformData'] as List<dynamic>?)?.cast<double>(),
      spectrumData: (map['spectrumData'] as List<dynamic>?)?.cast<double>(),
      lyrics: map['lyrics'] as String?,
      comments: map['comments'] as String?,
      description: map['description'] as String?,
      copyright: map['copyright'] as String?,
      publisher: map['publisher'] as String?,
      isrc: map['isrc'] as String?,
      upc: map['upc'] as String?,
      label: map['label'] as String?,
      catalogNumber: map['catalogNumber'] as String?,
      artistBio: map['artistBio'] as String?,
      artistTags: (map['artistTags'] as List<dynamic>?)?.cast<String>(),
      artistCountry: map['artistCountry'] as String?,
      artistFormedYear: map['artistFormedYear'] as int?,
      credits: (map['credits'] as List<dynamic>?)?.cast<String>(),
      featuring: (map['featuring'] as List<dynamic>?)?.cast<String>(),
      producers: (map['producers'] as List<dynamic>?)?.cast<String>(),
      writers: (map['writers'] as List<dynamic>?)?.cast<String>(),
      playCount: (map['playCount'] as num?)?.toDouble(),
      lastPlayed: map['lastPlayed'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastPlayed'] as int)
          : null,
      rating: (map['rating'] as num?)?.toDouble(),
      isFavorite: map['isFavorite'] as bool? ?? false,
      isExplicit: map['isExplicit'] as bool? ?? false,
      source: map['source'] as String?,
      playlistId: map['playlistId'] as String?,
      albumId: map['albumId'] as String?,
      artistId: map['artistId'] as String?,
    );
  }

  /// Create from AudioTrack (legacy compatibility)
  factory TrackEntity.fromAudioTrack(dynamic audioTrack) {
    // Handle the existing AudioTrack model
    final track = audioTrack as AudioTrack;
    return TrackEntity(
      id: track.id,
      path: track.path,
      title: track.displayTitle,
      artist: track.artist,
      album: track.album,
      albumArtist: track.albumArtist,
      duration: Duration(milliseconds: track.durationMs),
      year: track.year,
      lastModified: track.lastModified,
      trackNumber: track.trackNumber,
      trackTotal: track.trackTotal,
      genre: track.genre,
      composer: track.composer,
      format: track.extension.replaceFirst('.', ''),
      bitrate: track.bitrate,
      sampleRate: track.sampleRate,
      fileSize: track.fileSize,
      coverPath: track.albumArtPath,
      hasEmbeddedArt: track.hasEmbeddedArt,
      lyrics: track.lyrics,
      comments: track.comment,
    );
  }

  /// Copy with modifications
  TrackEntity copyWith({
    String? id,
    String? path,
    String? title,
    String? artist,
    String? album,
    String? albumArtist,
    Duration? duration,
    int? year,
    DateTime? lastModified,
    DateTime? dateAdded,
    int? trackNumber,
    int? trackTotal,
    int? discNumber,
    int? discTotal,
    String? genre,
    String? composer,
    String? lyricist,
    String? conductor,
    String? orchestra,
    String? key,
    double? bpm,
    String? format,
    String? codec,
    int? bitrate,
    int? sampleRate,
    int? channels,
    int? fileSize,
    String? coverUrl,
    String? coverPath,
    String? thumbnailUrl,
    bool? hasEmbeddedArt,
    List<double>? waveformData,
    List<double>? spectrumData,
    String? lyrics,
    String? comments,
    String? description,
    String? copyright,
    String? publisher,
    String? isrc,
    String? upc,
    String? label,
    String? catalogNumber,
    String? artistBio,
    List<String>? artistTags,
    String? artistCountry,
    int? artistFormedYear,
    List<String>? credits,
    List<String>? featuring,
    List<String>? producers,
    List<String>? writers,
    double? playCount,
    DateTime? lastPlayed,
    double? rating,
    bool? isFavorite,
    bool? isExplicit,
    String? source,
    String? playlistId,
    String? albumId,
    String? artistId,
  }) {
    return TrackEntity(
      id: id ?? this.id,
      path: path ?? this.path,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      albumArtist: albumArtist ?? this.albumArtist,
      duration: duration ?? this.duration,
      year: year ?? this.year,
      lastModified: lastModified ?? this.lastModified,
      dateAdded: dateAdded ?? this.dateAdded,
      trackNumber: trackNumber ?? this.trackNumber,
      trackTotal: trackTotal ?? this.trackTotal,
      discNumber: discNumber ?? this.discNumber,
      discTotal: discTotal ?? this.discTotal,
      genre: genre ?? this.genre,
      composer: composer ?? this.composer,
      lyricist: lyricist ?? this.lyricist,
      conductor: conductor ?? this.conductor,
      orchestra: orchestra ?? this.orchestra,
      key: key ?? this.key,
      bpm: bpm ?? this.bpm,
      format: format ?? this.format,
      codec: codec ?? this.codec,
      bitrate: bitrate ?? this.bitrate,
      sampleRate: sampleRate ?? this.sampleRate,
      channels: channels ?? this.channels,
      fileSize: fileSize ?? this.fileSize,
      coverUrl: coverUrl ?? this.coverUrl,
      coverPath: coverPath ?? this.coverPath,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      hasEmbeddedArt: hasEmbeddedArt ?? this.hasEmbeddedArt,
      waveformData: waveformData ?? this.waveformData,
      spectrumData: spectrumData ?? this.spectrumData,
      lyrics: lyrics ?? this.lyrics,
      comments: comments ?? this.comments,
      description: description ?? this.description,
      copyright: copyright ?? this.copyright,
      publisher: publisher ?? this.publisher,
      isrc: isrc ?? this.isrc,
      upc: upc ?? this.upc,
      label: label ?? this.label,
      catalogNumber: catalogNumber ?? this.catalogNumber,
      artistBio: artistBio ?? this.artistBio,
      artistTags: artistTags ?? this.artistTags,
      artistCountry: artistCountry ?? this.artistCountry,
      artistFormedYear: artistFormedYear ?? this.artistFormedYear,
      credits: credits ?? this.credits,
      featuring: featuring ?? this.featuring,
      producers: producers ?? this.producers,
      writers: writers ?? this.writers,
      playCount: playCount ?? this.playCount,
      lastPlayed: lastPlayed ?? this.lastPlayed,
      rating: rating ?? this.rating,
      isFavorite: isFavorite ?? this.isFavorite,
      isExplicit: isExplicit ?? this.isExplicit,
      source: source ?? this.source,
      playlistId: playlistId ?? this.playlistId,
      albumId: albumId ?? this.albumId,
      artistId: artistId ?? this.artistId,
    );
  }

  /// ---------------- EQUALITY ----------------

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TrackEntity && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'TrackEntity(id: $id, title: $displayTitle, artist: $displayArtist, duration: $formattedDuration)';
  }
}

/// =====================================================
/// TRACK LIST EXTENSIONS
/// =====================================================

extension TrackListExtensions on List<TrackEntity> {
  /// Sort by track number within albums
  List<TrackEntity> sortedByTrackNumber() {
    return [...this]..sort((a, b) {
      final albumCompare = a.album.compareTo(b.album);
      if (albumCompare != 0) return albumCompare;
      return (a.trackNumber ?? 0).compareTo(b.trackNumber ?? 0);
    });
  }

  /// Sort by artist then album
  List<TrackEntity> sortedByArtist() {
    return [...this]..sort((a, b) {
      final artistCompare = a.artist.compareTo(b.artist);
      if (artistCompare != 0) return artistCompare;
      final albumCompare = a.album.compareTo(b.album);
      if (albumCompare != 0) return albumCompare;
      return (a.trackNumber ?? 0).compareTo(b.trackNumber ?? 0);
    });
  }

  /// Filter by search query
  List<TrackEntity> search(String query) {
    final lowerQuery = query.toLowerCase();
    return where((track) => track.searchableText.contains(lowerQuery)).toList();
  }

  /// Filter by genre
  List<TrackEntity> byGenre(String genre) {
    return where(
      (track) => track.genre?.toLowerCase() == genre.toLowerCase(),
    ).toList();
  }

  /// Get total duration
  Duration get totalDuration {
    return fold(Duration.zero, (total, track) => total + track.duration);
  }

  /// Get formatted total duration
  String get formattedTotalDuration {
    final total = totalDuration;
    final hours = total.inHours;
    final minutes = total.inMinutes.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }
}
, caseSensitive: false),
    '',
  );
  final underscoreCount = '_'.allMatches(withoutExtension).length;
  final readable = underscoreCount >= 2
      ? withoutExtension.replaceAll(RegExp(r'_+'), ' ')
      : withoutExtension;
  return readable.replaceAll(RegExp(r'\s+'), ' ').trim();
}

class TrackEntity {
  /// ---------------- CORE IDENTIFICATION ----------------
  final String id;
  final String path;
  final String title;
  final String artist;
  final String album;
  final String? albumArtist;

  /// ---------------- TEMPORAL DATA ----------------
  final Duration duration;
  final int? year;
  final DateTime? lastModified;
  final DateTime? dateAdded;

  /// ---------------- TRACK POSITIONING ----------------
  final int? trackNumber;
  final int? trackTotal;
  final int? discNumber;
  final int? discTotal;

  /// ---------------- MUSICAL ATTRIBUTES ----------------
  final String? genre;
  final String? composer;
  final String? lyricist;
  final String? conductor;
  final String? orchestra;
  final String? key;
  final double? bpm;

  /// ---------------- TECHNICAL SPECS ----------------
  final String? format;
  final String? codec;
  final int? bitrate;
  final int? sampleRate;
  final int? channels;
  final int? fileSize;

  /// ---------------- MEDIA ASSETS ----------------
  final String? coverUrl;
  final String? coverPath;
  final String? thumbnailUrl;
  final bool hasEmbeddedArt;
  final List<double>? waveformData;
  final List<double>? spectrumData;

  /// ---------------- EXTENDED METADATA ----------------
  final String? lyrics;
  final String? comments;
  final String? description;
  final String? copyright;
  final String? publisher;
  final String? isrc;
  final String? upc;
  final String? label;
  final String? catalogNumber;

  /// ---------------- ARTIST INFO ----------------
  final String? artistBio;
  final List<String>? artistTags;
  final String? artistCountry;
  final int? artistFormedYear;
  final List<String>? credits;
  final List<String>? featuring;
  final List<String>? producers;
  final List<String>? writers;

  /// ---------------- PLAYBACK STATE ----------------
  final double? playCount;
  final DateTime? lastPlayed;
  final double? rating;
  final bool isFavorite;
  final bool isExplicit;

  /// ---------------- SOURCE INFO ----------------
  final String? source;
  final String? playlistId;
  final String? albumId;
  final String? artistId;

  const TrackEntity({
    required this.id,
    required this.path,
    required this.title,
    required this.artist,
    required this.album,
    this.albumArtist,
    required this.duration,
    this.year,
    this.lastModified,
    this.dateAdded,
    this.trackNumber,
    this.trackTotal,
    this.discNumber,
    this.discTotal,
    this.genre,
    this.composer,
    this.lyricist,
    this.conductor,
    this.orchestra,
    this.key,
    this.bpm,
    this.format,
    this.codec,
    this.bitrate,
    this.sampleRate,
    this.channels,
    this.fileSize,
    this.coverUrl,
    this.coverPath,
    this.thumbnailUrl,
    this.hasEmbeddedArt = false,
    this.waveformData,
    this.spectrumData,
    this.lyrics,
    this.comments,
    this.description,
    this.copyright,
    this.publisher,
    this.isrc,
    this.upc,
    this.label,
    this.catalogNumber,
    this.artistBio,
    this.artistTags,
    this.artistCountry,
    this.artistFormedYear,
    this.credits,
    this.featuring,
    this.producers,
    this.writers,
    this.playCount,
    this.lastPlayed,
    this.rating,
    this.isFavorite = false,
    this.isExplicit = false,
    this.source,
    this.playlistId,
    this.albumId,
    this.artistId,
  });

  /// ---------------- COMPUTED PROPERTIES ----------------

  /// Display title (falls back to a readable filename if metadata is empty).
  ///
  /// This is presentation-only: the original [title] and [path] remain intact.
  String get displayTitle {
    final sourceTitle = title.isNotEmpty && title != 'Unknown Title'
        ? title
        : path.split('/').last.split('\\').last;
    return _normalizeDisplayTitle(sourceTitle);
  }

  /// Display artist (never empty)
  String get displayArtist => artist.isNotEmpty ? artist : 'Unknown Artist';

  /// Display album (never empty)
  String get displayAlbum => album.isNotEmpty ? album : 'Unknown Album';

  /// Formatted duration (mm:ss or hh:mm:ss)
  String get formattedDuration {
    final seconds = duration.inSeconds;
    final minutes = duration.inMinutes.remainder(60);
    final hours = duration.inHours;

    final m = minutes.toString().padLeft(2, '0');
    final s = seconds.remainder(60).toString().padLeft(2, '0');

    if (hours > 0) {
      final h = hours.toString().padLeft(2, '0');
      return '$h:$m:$s';
    }
    return '$m:$s';
  }

  /// Formatted file size
  String get formattedFileSize {
    if (fileSize == null || fileSize! <= 0) return '';

    if (fileSize! < 1024 * 1024) {
      return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Formatted bitrate
  String get formattedBitrate {
    if (bitrate == null || bitrate! <= 0) return '';
    return '${(bitrate! / 1000).toStringAsFixed(0)} kbps';
  }

  /// File extension
  String get fileExtension {
    final dot = path.lastIndexOf('.');
    return dot > 0 ? path.substring(dot).toLowerCase() : '';
  }

  /// Quality label (e.g., "320kbps MP3", "FLAC Lossless")
  String get qualityLabel {
    final buffer = StringBuffer();

    if (bitrate != null && bitrate! > 0) {
      buffer.write('${(bitrate! / 1000).round()}kbps ');
    }

    if (format != null && format!.isNotEmpty) {
      buffer.write(format!.toUpperCase());
    } else {
      buffer.write(fileExtension.toUpperCase().replaceFirst('.', ''));
    }

    if (sampleRate != null && sampleRate! >= 44100) {
      buffer.write(' ${(sampleRate! / 1000).round()}kHz');
    }

    return buffer.toString().trim();
  }

  /// Full artist display with featured artists
  String get fullArtistDisplay {
    final buffer = StringBuffer(displayArtist);
    if (featuring != null && featuring!.isNotEmpty) {
      buffer.write(' ft. ${featuring!.join(', ')}');
    }
    return buffer.toString();
  }

  /// Searchable text (for search functionality)
  String get searchableText {
    return [
      title,
      artist,
      album,
      albumArtist,
      genre,
      composer,
      label,
      ...(artistTags ?? []),
    ].where((s) => s != null && s.isNotEmpty).join(' ').toLowerCase();
  }

  /// ---------------- CONVERSION METHODS ----------------

  /// Convert to Map for storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'path': path,
      'title': title,
      'artist': artist,
      'album': album,
      'albumArtist': albumArtist,
      'durationMs': duration.inMilliseconds,
      'year': year,
      'lastModified': lastModified?.millisecondsSinceEpoch,
      'dateAdded': dateAdded?.millisecondsSinceEpoch,
      'trackNumber': trackNumber,
      'trackTotal': trackTotal,
      'discNumber': discNumber,
      'discTotal': discTotal,
      'genre': genre,
      'composer': composer,
      'lyricist': lyricist,
      'conductor': conductor,
      'orchestra': orchestra,
      'key': key,
      'bpm': bpm,
      'format': format,
      'codec': codec,
      'bitrate': bitrate,
      'sampleRate': sampleRate,
      'channels': channels,
      'fileSize': fileSize,
      'coverUrl': coverUrl,
      'coverPath': coverPath,
      'thumbnailUrl': thumbnailUrl,
      'hasEmbeddedArt': hasEmbeddedArt,
      'waveformData': waveformData,
      'spectrumData': spectrumData,
      'lyrics': lyrics,
      'comments': comments,
      'description': description,
      'copyright': copyright,
      'publisher': publisher,
      'isrc': isrc,
      'upc': upc,
      'label': label,
      'catalogNumber': catalogNumber,
      'artistBio': artistBio,
      'artistTags': artistTags,
      'artistCountry': artistCountry,
      'artistFormedYear': artistFormedYear,
      'credits': credits,
      'featuring': featuring,
      'producers': producers,
      'writers': writers,
      'playCount': playCount,
      'lastPlayed': lastPlayed?.millisecondsSinceEpoch,
      'rating': rating,
      'isFavorite': isFavorite,
      'isExplicit': isExplicit,
      'source': source,
      'playlistId': playlistId,
      'albumId': albumId,
      'artistId': artistId,
    };
  }

  /// Create from Map
  factory TrackEntity.fromMap(Map<String, dynamic> map) {
    return TrackEntity(
      id: map['id'] as String? ?? '',
      path: map['path'] as String? ?? '',
      title: map['title'] as String? ?? 'Unknown Title',
      artist: map['artist'] as String? ?? 'Unknown Artist',
      album: map['album'] as String? ?? 'Unknown Album',
      albumArtist: map['albumArtist'] as String?,
      duration: Duration(milliseconds: map['durationMs'] as int? ?? 0),
      year: map['year'] as int?,
      lastModified: map['lastModified'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastModified'] as int)
          : null,
      dateAdded: map['dateAdded'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['dateAdded'] as int)
          : null,
      trackNumber: map['trackNumber'] as int?,
      trackTotal: map['trackTotal'] as int?,
      discNumber: map['discNumber'] as int?,
      discTotal: map['discTotal'] as int?,
      genre: map['genre'] as String?,
      composer: map['composer'] as String?,
      lyricist: map['lyricist'] as String?,
      conductor: map['conductor'] as String?,
      orchestra: map['orchestra'] as String?,
      key: map['key'] as String?,
      bpm: (map['bpm'] as num?)?.toDouble(),
      format: map['format'] as String?,
      codec: map['codec'] as String?,
      bitrate: map['bitrate'] as int?,
      sampleRate: map['sampleRate'] as int?,
      channels: map['channels'] as int?,
      fileSize: map['fileSize'] as int?,
      coverUrl: map['coverUrl'] as String?,
      coverPath: map['coverPath'] as String?,
      thumbnailUrl: map['thumbnailUrl'] as String?,
      hasEmbeddedArt: map['hasEmbeddedArt'] as bool? ?? false,
      waveformData: (map['waveformData'] as List<dynamic>?)?.cast<double>(),
      spectrumData: (map['spectrumData'] as List<dynamic>?)?.cast<double>(),
      lyrics: map['lyrics'] as String?,
      comments: map['comments'] as String?,
      description: map['description'] as String?,
      copyright: map['copyright'] as String?,
      publisher: map['publisher'] as String?,
      isrc: map['isrc'] as String?,
      upc: map['upc'] as String?,
      label: map['label'] as String?,
      catalogNumber: map['catalogNumber'] as String?,
      artistBio: map['artistBio'] as String?,
      artistTags: (map['artistTags'] as List<dynamic>?)?.cast<String>(),
      artistCountry: map['artistCountry'] as String?,
      artistFormedYear: map['artistFormedYear'] as int?,
      credits: (map['credits'] as List<dynamic>?)?.cast<String>(),
      featuring: (map['featuring'] as List<dynamic>?)?.cast<String>(),
      producers: (map['producers'] as List<dynamic>?)?.cast<String>(),
      writers: (map['writers'] as List<dynamic>?)?.cast<String>(),
      playCount: (map['playCount'] as num?)?.toDouble(),
      lastPlayed: map['lastPlayed'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastPlayed'] as int)
          : null,
      rating: (map['rating'] as num?)?.toDouble(),
      isFavorite: map['isFavorite'] as bool? ?? false,
      isExplicit: map['isExplicit'] as bool? ?? false,
      source: map['source'] as String?,
      playlistId: map['playlistId'] as String?,
      albumId: map['albumId'] as String?,
      artistId: map['artistId'] as String?,
    );
  }

  /// Create from AudioTrack (legacy compatibility)
  factory TrackEntity.fromAudioTrack(dynamic audioTrack) {
    // Handle the existing AudioTrack model
    final track = audioTrack as AudioTrack;
    return TrackEntity(
      id: track.id,
      path: track.path,
      title: track.displayTitle,
      artist: track.artist,
      album: track.album,
      albumArtist: track.albumArtist,
      duration: Duration(milliseconds: track.durationMs),
      year: track.year,
      lastModified: track.lastModified,
      trackNumber: track.trackNumber,
      trackTotal: track.trackTotal,
      genre: track.genre,
      composer: track.composer,
      format: track.extension.replaceFirst('.', ''),
      bitrate: track.bitrate,
      sampleRate: track.sampleRate,
      fileSize: track.fileSize,
      coverPath: track.albumArtPath,
      hasEmbeddedArt: track.hasEmbeddedArt,
      lyrics: track.lyrics,
      comments: track.comment,
    );
  }

  /// Copy with modifications
  TrackEntity copyWith({
    String? id,
    String? path,
    String? title,
    String? artist,
    String? album,
    String? albumArtist,
    Duration? duration,
    int? year,
    DateTime? lastModified,
    DateTime? dateAdded,
    int? trackNumber,
    int? trackTotal,
    int? discNumber,
    int? discTotal,
    String? genre,
    String? composer,
    String? lyricist,
    String? conductor,
    String? orchestra,
    String? key,
    double? bpm,
    String? format,
    String? codec,
    int? bitrate,
    int? sampleRate,
    int? channels,
    int? fileSize,
    String? coverUrl,
    String? coverPath,
    String? thumbnailUrl,
    bool? hasEmbeddedArt,
    List<double>? waveformData,
    List<double>? spectrumData,
    String? lyrics,
    String? comments,
    String? description,
    String? copyright,
    String? publisher,
    String? isrc,
    String? upc,
    String? label,
    String? catalogNumber,
    String? artistBio,
    List<String>? artistTags,
    String? artistCountry,
    int? artistFormedYear,
    List<String>? credits,
    List<String>? featuring,
    List<String>? producers,
    List<String>? writers,
    double? playCount,
    DateTime? lastPlayed,
    double? rating,
    bool? isFavorite,
    bool? isExplicit,
    String? source,
    String? playlistId,
    String? albumId,
    String? artistId,
  }) {
    return TrackEntity(
      id: id ?? this.id,
      path: path ?? this.path,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      albumArtist: albumArtist ?? this.albumArtist,
      duration: duration ?? this.duration,
      year: year ?? this.year,
      lastModified: lastModified ?? this.lastModified,
      dateAdded: dateAdded ?? this.dateAdded,
      trackNumber: trackNumber ?? this.trackNumber,
      trackTotal: trackTotal ?? this.trackTotal,
      discNumber: discNumber ?? this.discNumber,
      discTotal: discTotal ?? this.discTotal,
      genre: genre ?? this.genre,
      composer: composer ?? this.composer,
      lyricist: lyricist ?? this.lyricist,
      conductor: conductor ?? this.conductor,
      orchestra: orchestra ?? this.orchestra,
      key: key ?? this.key,
      bpm: bpm ?? this.bpm,
      format: format ?? this.format,
      codec: codec ?? this.codec,
      bitrate: bitrate ?? this.bitrate,
      sampleRate: sampleRate ?? this.sampleRate,
      channels: channels ?? this.channels,
      fileSize: fileSize ?? this.fileSize,
      coverUrl: coverUrl ?? this.coverUrl,
      coverPath: coverPath ?? this.coverPath,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      hasEmbeddedArt: hasEmbeddedArt ?? this.hasEmbeddedArt,
      waveformData: waveformData ?? this.waveformData,
      spectrumData: spectrumData ?? this.spectrumData,
      lyrics: lyrics ?? this.lyrics,
      comments: comments ?? this.comments,
      description: description ?? this.description,
      copyright: copyright ?? this.copyright,
      publisher: publisher ?? this.publisher,
      isrc: isrc ?? this.isrc,
      upc: upc ?? this.upc,
      label: label ?? this.label,
      catalogNumber: catalogNumber ?? this.catalogNumber,
      artistBio: artistBio ?? this.artistBio,
      artistTags: artistTags ?? this.artistTags,
      artistCountry: artistCountry ?? this.artistCountry,
      artistFormedYear: artistFormedYear ?? this.artistFormedYear,
      credits: credits ?? this.credits,
      featuring: featuring ?? this.featuring,
      producers: producers ?? this.producers,
      writers: writers ?? this.writers,
      playCount: playCount ?? this.playCount,
      lastPlayed: lastPlayed ?? this.lastPlayed,
      rating: rating ?? this.rating,
      isFavorite: isFavorite ?? this.isFavorite,
      isExplicit: isExplicit ?? this.isExplicit,
      source: source ?? this.source,
      playlistId: playlistId ?? this.playlistId,
      albumId: albumId ?? this.albumId,
      artistId: artistId ?? this.artistId,
    );
  }

  /// ---------------- EQUALITY ----------------

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TrackEntity && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'TrackEntity(id: $id, title: $displayTitle, artist: $displayArtist, duration: $formattedDuration)';
  }
}

/// =====================================================
/// TRACK LIST EXTENSIONS
/// =====================================================

extension TrackListExtensions on List<TrackEntity> {
  /// Sort by track number within albums
  List<TrackEntity> sortedByTrackNumber() {
    return [...this]..sort((a, b) {
      final albumCompare = a.album.compareTo(b.album);
      if (albumCompare != 0) return albumCompare;
      return (a.trackNumber ?? 0).compareTo(b.trackNumber ?? 0);
    });
  }

  /// Sort by artist then album
  List<TrackEntity> sortedByArtist() {
    return [...this]..sort((a, b) {
      final artistCompare = a.artist.compareTo(b.artist);
      if (artistCompare != 0) return artistCompare;
      final albumCompare = a.album.compareTo(b.album);
      if (albumCompare != 0) return albumCompare;
      return (a.trackNumber ?? 0).compareTo(b.trackNumber ?? 0);
    });
  }

  /// Filter by search query
  List<TrackEntity> search(String query) {
    final lowerQuery = query.toLowerCase();
    return where((track) => track.searchableText.contains(lowerQuery)).toList();
  }

  /// Filter by genre
  List<TrackEntity> byGenre(String genre) {
    return where(
      (track) => track.genre?.toLowerCase() == genre.toLowerCase(),
    ).toList();
  }

  /// Get total duration
  Duration get totalDuration {
    return fold(Duration.zero, (total, track) => total + track.duration);
  }

  /// Get formatted total duration
  String get formattedTotalDuration {
    final total = totalDuration;
    final hours = total.inHours;
    final minutes = total.inMinutes.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }
}

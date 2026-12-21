// cspell:disable
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:id3tag/id3tag.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/audio_track.dart';
import '../core/logger.dart';
import 'smart_index_service.dart';

/// Service d'extraction ET de persistance des métadonnées audio
///
/// MP3  → ID3v1 / ID3v2 (titre, artiste, album, genre, année, artwork)
/// Autres formats → fallback nom de fichier + attributs système
/// Métadonnées utilisateur → SharedPreferences (override système)
class MetadataService {
  static final MetadataService _instance = MetadataService._internal();
  factory MetadataService() => _instance;
  MetadataService._internal();

  // ────────────────────────────────────────────────
  // ASYNC (main thread)
  // ────────────────────────────────────────────────

  Future<AudioTrack?> extractMetadata(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;

      final fileSize = await file.length();
      final lastModified = await file.lastModified();
      final fallbackTitle = _titleFromPath(filePath);

      var title = fallbackTitle;
      var artist = 'Unknown Artist';
      var album = 'Unknown Album';
      String? genre;
      int? year;
      String? albumArtPath;
      var hasEmbeddedArt = false;
      var durationMs = 0;

      if (filePath.toLowerCase().endsWith('.mp3')) {
        try {
          final parser = ID3TagReader(file);
          final tag = await parser.readTag();

          if (tag.title != null && tag.title!.trim().isNotEmpty) {
            title = tag.title!.trim();
          }
          if (tag.artist != null && tag.artist!.trim().isNotEmpty) {
            artist = tag.artist!.trim();
          }
          if (tag.album != null && tag.album!.trim().isNotEmpty) {
            album = tag.album!.trim();
          }
          final genreFrame = tag.frameWithTypeAndName<TextInformation>('TCON');
          if (genreFrame != null && genreFrame.value.trim().isNotEmpty) {
            genre = genreFrame.value.trim();
          }
          final yearFrame = tag.frameWithTypeAndName<TextInformation>('TYER');
          if (yearFrame != null) {
            year = int.tryParse(yearFrame.value.trim());
          }
          // Extract duration from TLEN frame (ID3v2.4)
          final durationFrame = tag.frameWithTypeAndName<TextInformation>(
            'TLEN',
          );
          if (durationFrame != null) {
            durationMs = int.tryParse(durationFrame.value.trim()) ?? 0;
          }
          if (tag.pictures.isNotEmpty) {
            albumArtPath = await _saveArtwork(
              filePath,
              tag.pictures.first.imageData,
            );
            hasEmbeddedArt = albumArtPath != null;
          }
        } catch (e) {
          if (kDebugMode) {
            Logger.error('ID3 parse error [$filePath]: $e', 'metadata_service');
          }
        }
      }

      if (durationMs == 0) {
        durationMs = _estimateDurationMs(file, fileSize.toInt());
      }

      return AudioTrack(
        id: AudioTrack.generateId(filePath),
        path: filePath,
        title: title,
        artist: artist,
        album: album,
        durationMs: durationMs,
        genre: genre,
        year: year,
        fileSize: fileSize.toInt(),
        lastModified: lastModified,
        albumArtPath: albumArtPath,
        hasEmbeddedArt: hasEmbeddedArt,
      );
    } catch (e) {
      if (kDebugMode) {
        Logger.error(
          'extractMetadata error [$filePath]: $e',
          'metadata_service',
        );
      }
      return null;
    }
  }

  // ────────────────────────────────────────────────
  // SYNC (for compute/isolate)
  // ────────────────────────────────────────────────

  AudioTrack? extractMetadataSync(String filePath) {
    try {
      final file = File(filePath);
      if (!file.existsSync()) return null;

      final fileSize = file.lengthSync();
      final lastModified = file.lastModifiedSync();
      final fallbackTitle = _titleFromPath(filePath);

      var title = fallbackTitle;
      var artist = 'Unknown Artist';
      var album = 'Unknown Album';
      String? genre;
      int? year;
      var durationMs = 0;

      if (filePath.toLowerCase().endsWith('.mp3')) {
        try {
          final parser = ID3TagReader(file);
          final tag = parser.readTagSync();

          if (tag.title != null && tag.title!.trim().isNotEmpty) {
            title = tag.title!.trim();
          }
          if (tag.artist != null && tag.artist!.trim().isNotEmpty) {
            artist = tag.artist!.trim();
          }
          if (tag.album != null && tag.album!.trim().isNotEmpty) {
            album = tag.album!.trim();
          }
          final genreFrame = tag.frameWithTypeAndName<TextInformation>('TCON');
          if (genreFrame != null && genreFrame.value.trim().isNotEmpty) {
            genre = genreFrame.value.trim();
          }
          final yearFrame = tag.frameWithTypeAndName<TextInformation>('TYER');
          if (yearFrame != null) {
            year = int.tryParse(yearFrame.value.trim());
          }
          // Extract duration from TLEN frame (ID3v2.4)
          final durationFrame = tag.frameWithTypeAndName<TextInformation>(
            'TLEN',
          );
          if (durationFrame != null) {
            durationMs = int.tryParse(durationFrame.value.trim()) ?? 0;
          }
        } catch (_) {}
      }

      if (durationMs == 0) {
        durationMs = _estimateDurationMs(file, fileSize);
      }

      return AudioTrack(
        id: AudioTrack.generateId(filePath),
        path: filePath,
        title: title,
        artist: artist,
        album: album,
        durationMs: durationMs,
        genre: genre,
        year: year,
        fileSize: fileSize.toInt(),
        lastModified: lastModified,
      );
    } catch (e) {
      return null;
    }
  }

  // ────────────────────────────────────────────────
  // ARTWORK
  // ────────────────────────────────────────────────

  Future<List<int>?> extractArtwork(String filePath) async {
    if (!filePath.toLowerCase().endsWith('.mp3')) return null;
    try {
      final parser = ID3TagReader(File(filePath));
      final tag = await parser.readTag();
      if (tag.pictures.isNotEmpty) {
        return tag.pictures.first.imageData;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<int>?> getAlbumArt(String albumId, {int size = 200}) async =>
      null;

  Future<List<int>?> getSongArt(String songId, {int size = 300}) async => null;

  Future<List<AudioTrack>> querySystemSongs() async => [];

  void dispose() {}

  // ────────────────────────────────────────────────
  // HELPERS
  // ────────────────────────────────────────────────

  /// Extracts a clean title from the file path as fallback
  static String _titleFromPath(String filePath) {
    final fileName = filePath.split('/').last.split('\\').last;
    final dot = fileName.lastIndexOf('.');
    return AudioTrack.cleanDisplayTitle(
      dot > 0 ? fileName.substring(0, dot) : fileName,
    );
  }

  // ────────────────────────────────────────────────
  // DURATION — estimation pure Dart (isolate-safe)
  // ────────────────────────────────────────────────

  /// Estime la durée en ms depuis les en-têtes du fichier (MP3, MP4/M4A/3GP,
  /// WAV). Aucun MethodChannel : utilisable dans un isolate de scan.
  /// Retourne 0 si le format n'est pas reconnu.
  static int _estimateDurationMs(File file, int fileSize) {
    RandomAccessFile? raf;
    try {
      raf = file.openSync();
      final header = raf.readSync(12);
      if (header.length >= 8 &&
          String.fromCharCodes(header.sublist(4, 8)) == 'ftyp') {
        return _mp4DurationMs(raf);
      }
      if (header.length >= 12 &&
          String.fromCharCodes(header.sublist(0, 4)) == 'RIFF' &&
          String.fromCharCodes(header.sublist(8, 12)) == 'WAVE') {
        return _wavDurationMs(raf);
      }
      return _mp3DurationMs(raf, fileSize);
    } catch (_) {
      return 0;
    } finally {
      raf?.closeSync();
    }
  }

  static int _be32(List<int> b, int o) =>
      (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

  static int _le32(List<int> b, int o) =>
      b[o] | (b[o + 1] << 8) | (b[o + 2] << 16) | (b[o + 3] << 24);

  /// Durée MP3 ≈ fileSize*8 / bitrate, lu dans le premier frame MPEG valide.
  static int _mp3DurationMs(RandomAccessFile raf, int fileSize) {
    var offset = 0;
    raf.setPositionSync(0);
    final head = raf.readSync(10);
    if (head.length >= 10 &&
        head[0] == 0x49 &&
        head[1] == 0x44 &&
        head[2] == 0x33) {
      // ID3v2 — taille syncsafe (4×7 bits) → sauter le tag complet
      final tagSize = (head[6] & 0x7F) << 21 |
          (head[7] & 0x7F) << 14 |
          (head[8] & 0x7F) << 7 |
          (head[9] & 0x7F);
      offset = 10 + tagSize;
    }
    const maxScan = 128 * 1024;
    final scanLen = (fileSize - offset).clamp(0, maxScan);
    raf.setPositionSync(offset);
    final bytes = raf.readSync(scanLen);
    for (var i = 0; i + 3 < bytes.length; i++) {
      if (bytes[i] != 0xFF || (bytes[i + 1] & 0xE0) != 0xE0) continue;
      final version = (bytes[i + 1] >> 3) & 0x03;
      final layer = (bytes[i + 1] >> 1) & 0x03;
      final bitrateIndex = (bytes[i + 2] >> 4) & 0x0F;
      final sampleRateIndex = (bytes[i + 2] >> 2) & 0x03;
      if (version == 1 ||
          layer != 1 ||
          bitrateIndex == 0 ||
          bitrateIndex == 15 ||
          sampleRateIndex == 3) {
        continue;
      }
      const mpeg1Layer3 = [
        0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320,
      ];
      const mpeg2Layer3 = [
        0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160,
      ];
      final kbps = (version == 3 ? mpeg1Layer3 : mpeg2Layer3)[bitrateIndex];
      if (kbps <= 0) return 0;
      // fileSize*8 bits / (kbps*1000 bps) s → fileSize*8/kbps ms
      return (fileSize * 8) ~/ kbps;
    }
    return 0;
  }

  /// Durée exacte MP4/M4A/3GP via la box mvhd (timescale + duration).
  static int _mp4DurationMs(RandomAccessFile raf) {
    final fileEnd = raf.lengthSync();
    final moov = _findBox(raf, 'moov', 0, fileEnd);
    if (moov == null) return 0;
    final mvhd = _findBox(raf, 'mvhd', moov[0], moov[1]);
    if (mvhd == null) return 0;
    raf.setPositionSync(mvhd[0]);
    final body = raf.readSync(32);
    if (body.length < 20) return 0;
    final int timescale;
    final int duration;
    if (body[0] == 1 && body.length >= 32) {
      timescale = _be32(body, 20);
      duration = _be32(body, 24) * 0x100000000 + _be32(body, 28);
    } else {
      timescale = _be32(body, 12);
      duration = _be32(body, 16);
    }
    if (timescale <= 0) return 0;
    return (duration * 1000 / timescale).round();
  }

  /// Retourne [débutContenu, finBox] de la première box [type] entre
  /// [start] et [end], ou null.
  static List<int>? _findBox(
    RandomAccessFile raf,
    String type,
    int start,
    int end,
  ) {
    var pos = start;
    while (pos + 8 <= end) {
      raf.setPositionSync(pos);
      final header = raf.readSync(8);
      if (header.length < 8) return null;
      var size = _be32(header, 0);
      var headerSize = 8;
      if (size == 1) {
        final ext = raf.readSync(8);
        if (ext.length < 8) return null;
        size = _be32(ext, 0) * 0x100000000 + _be32(ext, 4);
        headerSize = 16;
      } else if (size == 0) {
        size = end - pos;
      }
      if (size < headerSize) return null;
      if (String.fromCharCodes(header.sublist(4, 8)) == type) {
        return [pos + headerSize, pos + size];
      }
      pos += size;
    }
    return null;
  }

  /// Durée exacte WAV via le chunk 'fmt ' (byteRate) et 'data' (taille).
  static int _wavDurationMs(RandomAccessFile raf) {
    final end = raf.lengthSync();
    var pos = 12; // après l'en-tête RIFF
    var byteRate = 0;
    while (pos + 8 <= end) {
      raf.setPositionSync(pos);
      final header = raf.readSync(8);
      if (header.length < 8) return 0;
      final size = _le32(header, 4);
      final contentStart = pos + 8;
      final type = String.fromCharCodes(header.sublist(0, 4));
      if (type == 'fmt ' && size >= 16) {
        final fmt = raf.readSync(16);
        if (fmt.length < 16) return 0;
        byteRate = _le32(fmt, 8);
      } else if (type == 'data') {
        return byteRate > 0 ? (size * 1000 / byteRate).round() : 0;
      }
      pos = contentStart + size + (size.isOdd ? 1 : 0);
    }
    return 0;
  }

  /// Saves embedded artwork to the temp cache and returns its path
  Future<String?> _saveArtwork(String trackPath, List<int> imageData) async {
    try {
      final cacheDir = await getTemporaryDirectory();
      final artDir = Directory('${cacheDir.path}/mudoo_art');
      if (!await artDir.exists()) await artDir.create(recursive: true);

      final trackId = AudioTrack.generateId(trackPath);
      final artFile = File('${artDir.path}/$trackId.jpg');
      await artFile.writeAsBytes(imageData);
      return artFile.path;
    } catch (_) {
      return null;
    }
  }

  // ────────────────────────────────────────────────
  // USER EDITABLE METADATA (SharedPreferences)
  // ────────────────────────────────────────────────

  SharedPreferences? _prefs;
  final Map<String, UserEditableMetadata> _metadataCache = {};

  Future<void> _initPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// Sauvegarder les métadonnées utilisateur
  Future<void> saveUserMetadata(UserEditableMetadata metadata) async {
    await _initPrefs();
    _metadataCache[metadata.trackId] = metadata;

    final key = 'user_metadata_${metadata.trackId}';
    final json = jsonEncode(metadata.toMap());
    await _prefs!.setString(key, json);

    // Track modified IDs
    final ids = _prefs!.getStringList('user_metadata_track_ids') ?? [];
    if (!ids.contains(metadata.trackId)) {
      ids.add(metadata.trackId);
      await _prefs!.setStringList('user_metadata_track_ids', ids);
    }

    // Trigger smart indexing for recommendations
    await _triggerSmartIndex(metadata);
  }

  /// Trigger smart indexing after metadata update
  Future<void> _triggerSmartIndex(UserEditableMetadata metadata) async {
    try {
      // Create a map representation for the SmartIndexService
      final trackData = {
        'id': metadata.trackId,
        'genre': null, // Will be fetched from base track if needed
        'category': metadata.category,
        'mood': metadata.mood,
        'rating': metadata.rating,
        'tags': metadata.tags,
      };

      await SmartIndexService().reindex(trackData);
    } catch (e) {
      // Silently fail - don't block user experience
      if (kDebugMode) {
        Logger.error('SmartIndex trigger error: $e', 'metadata_service');
      }
    }
  }

  /// Récupérer les métadonnées utilisateur
  Future<UserEditableMetadata?> getUserMetadata(String trackId) async {
    // Check cache first
    if (_metadataCache.containsKey(trackId)) {
      return _metadataCache[trackId];
    }

    await _initPrefs();
    final key = 'user_metadata_$trackId';
    final json = _prefs!.getString(key);

    if (json != null) {
      try {
        final map = jsonDecode(json) as Map<String, dynamic>;
        final metadata = UserEditableMetadata.fromMap(map);
        _metadataCache[trackId] = metadata;
        return metadata;
      } catch (e) {
        if (kDebugMode) {
          Logger.error('Parse user metadata error: $e', 'metadata_service');
        }
        return null;
      }
    }

    return null;
  }

  /// Get all user metadata
  Future<Map<String, UserEditableMetadata>> getAllUserMetadata() async {
    await _initPrefs();
    final ids = _prefs!.getStringList('user_metadata_track_ids') ?? [];
    final result = <String, UserEditableMetadata>{};

    for (final id in ids) {
      final metadata = await getUserMetadata(id);
      if (metadata != null) {
        result[id] = metadata;
      }
    }

    return result;
  }

  /// Delete user metadata
  Future<void> deleteUserMetadata(String trackId) async {
    await _initPrefs();
    _metadataCache.remove(trackId);

    final key = 'user_metadata_$trackId';
    await _prefs!.remove(key);

    final ids = _prefs!.getStringList('user_metadata_track_ids') ?? [];
    ids.remove(trackId);
    await _prefs!.setStringList('user_metadata_track_ids', ids);
  }

  /// Get cached custom cover path if present in memory
  String? getCachedCustomCoverPath(String trackId) =>
      _metadataCache[trackId]?.customCoverPath;

  /// Clear memory cache
  void clearMetadataCache() {
    _metadataCache.clear();
  }
}

/// ============================================
/// USER EDITABLE METADATA MODEL
/// ============================================

class UserEditableMetadata {
  final String trackId;
  final String? category;
  final String? mood;
  final String? userNotes;
  final int? rating;
  final List<String>? tags;
  final DateTime? releaseDate;
  final int? discNumber;
  final String? customCoverPath;
  final String? backgroundArtPath;
  final DateTime? lastModified;

  UserEditableMetadata({
    required this.trackId,
    this.category,
    this.mood,
    this.userNotes,
    this.rating,
    this.tags,
    this.releaseDate,
    this.discNumber,
    this.customCoverPath,
    this.backgroundArtPath,
    this.lastModified,
  });

  Map<String, dynamic> toMap() {
    return {
      'trackId': trackId,
      'category': category,
      'mood': mood,
      'userNotes': userNotes,
      'rating': rating,
      'tags': tags,
      'releaseDate': releaseDate?.millisecondsSinceEpoch,
      'discNumber': discNumber,
      'customCoverPath': customCoverPath,
      'backgroundArtPath': backgroundArtPath,
      'lastModified': lastModified?.millisecondsSinceEpoch,
    };
  }

  factory UserEditableMetadata.fromMap(Map<String, dynamic> map) {
    return UserEditableMetadata(
      trackId: (map['trackId'] as String?) ?? '',
      category: map['category'] as String?,
      mood: map['mood'] as String?,
      userNotes: map['userNotes'] as String?,
      rating: map['rating'] as int?,
      tags: map['tags'] != null
          ? List<String>.from(map['tags'] as List<dynamic>)
          : null,
      releaseDate: map['releaseDate'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['releaseDate'] as int)
          : null,
      discNumber: map['discNumber'] as int?,
      customCoverPath: map['customCoverPath'] as String?,
      backgroundArtPath: map['backgroundArtPath'] as String?,
      lastModified: map['lastModified'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastModified'] as int)
          : null,
    );
  }

  UserEditableMetadata copyWith({
    String? trackId,
    String? category,
    String? mood,
    String? userNotes,
    int? rating,
    List<String>? tags,
    DateTime? releaseDate,
    int? discNumber,
    String? customCoverPath,
    String? backgroundArtPath,
    DateTime? lastModified,
  }) {
    return UserEditableMetadata(
      trackId: trackId ?? this.trackId,
      category: category ?? this.category,
      mood: mood ?? this.mood,
      userNotes: userNotes ?? this.userNotes,
      rating: rating ?? this.rating,
      tags: tags ?? this.tags,
      releaseDate: releaseDate ?? this.releaseDate,
      discNumber: discNumber ?? this.discNumber,
      customCoverPath: customCoverPath ?? this.customCoverPath,
      backgroundArtPath: backgroundArtPath ?? this.backgroundArtPath,
      lastModified: lastModified ?? this.lastModified,
    );
  }
}

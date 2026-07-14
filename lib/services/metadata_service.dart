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
          // If no TLEN, try to estimate from bitrate and file size
          if (durationMs == 0) {
            final bitrateFrame = tag.frameWithTypeAndName<TextInformation>(
              'TBPM',
            );
            final bitrate = bitrateFrame != null
                ? int.tryParse(bitrateFrame.value.trim())
                : null;
            if (bitrate != null && bitrate > 0) {
              // Estimate: (fileSize in bits) / (bitrate in bits/sec) = seconds
              durationMs = ((fileSize * 8) / (bitrate * 1000) * 1000).round();
            }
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
          // If no TLEN, try to estimate from bitrate and file size
          if (durationMs == 0) {
            final bitrateFrame = tag.frameWithTypeAndName<TextInformation>(
              'TBPM',
            );
            final bitrate = bitrateFrame != null
                ? int.tryParse(bitrateFrame.value.trim())
                : null;
            if (bitrate != null && bitrate > 0) {
              // Estimate: (fileSize in bits) / (bitrate in bits/sec) = seconds
              durationMs = ((fileSize * 8) / (bitrate * 1000) * 1000).round();
            }
          }
        } catch (_) {}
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
    return dot > 0 ? fileName.substring(0, dot) : fileName;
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

  /// Synchronously return a custom cover path from the in-memory cache.
  /// Returns null if the track is not cached or has no custom cover.
  String? getCachedCustomCoverPath(String trackId) {
    return _metadataCache[trackId]?.customCoverPath;
  }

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

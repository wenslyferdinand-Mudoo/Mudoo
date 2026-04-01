import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:id3tag/id3tag.dart';
import 'package:path_provider/path_provider.dart';
import '../models/audio_track.dart';
import '../core/logger.dart';

/// Service d'extraction de métadonnées audio via id3tag
///
/// MP3  → ID3v1 / ID3v2 (titre, artiste, album, genre, année, artwork)
/// Autres formats → fallback nom de fichier + attributs système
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
        durationMs: 0,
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
        } catch (_) {}
      }

      return AudioTrack(
        id: AudioTrack.generateId(filePath),
        path: filePath,
        title: title,
        artist: artist,
        album: album,
        durationMs: 0,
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
}

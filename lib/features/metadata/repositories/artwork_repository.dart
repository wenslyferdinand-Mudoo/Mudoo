import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../../core/database/database_service.dart';
import '../../../core/logger.dart';

/// Repository for managing artwork (album covers, artist images) storage and metadata.
class ArtworkRepository {
  final MudooDatabase _db;
  static const String _artDirName = 'mudoo_art';

  ArtworkRepository({MudooDatabase? db}) : _db = db ?? MudooDatabase();

  /// Gets the directory where artwork is stored.
  Future<Directory> get _artDir async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${appDir.path}/$_artDirName');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Saves artwork bytes to the local storage using hash-based deduplication.
  /// Returns the path to the saved artwork file.
  Future<String?> saveArtwork(
    List<int> bytes, {
    String extension = 'jpg',
  }) async {
    try {
      if (bytes.isEmpty) return null;

      // Security check: validate extension and prevent path traversal
      const allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};
      final cleanExtension = extension.toLowerCase().replaceAll('.', '');
      if (!allowedExtensions.contains(cleanExtension) ||
          extension.contains('/') ||
          extension.contains('\\')) {
        Logger.warning(
          'ArtworkRepository: blocked saving artwork with invalid extension: $extension',
        );
        return null;
      }

      final hash = md5.convert(bytes).toString();
      final dir = await _artDir;
      final fileName = '$hash.$cleanExtension';
      final file = File('${dir.path}/$fileName');

      // Hash-based deduplication: if file exists, it's the same content
      if (await file.exists()) {
        Logger.debug('ArtworkRepository: duplicate found, using existing file: $fileName');
        return file.path;
      }

      await file.writeAsBytes(bytes);
      Logger.info('ArtworkRepository: saved new artwork: $fileName');
      return file.path;
    } catch (e, st) {
      Logger.error('ArtworkRepository: failed to save artwork', 'artwork_repository', e, st);
      return null;
    }
  }

  /// Deletes an artwork file by its path.
  Future<bool> deleteArtwork(String path) async {
    try {
      final dir = await _artDir;
      final canonicalDir = p.canonicalize(dir.path);
      final canonicalPath = p.canonicalize(path);

      // Security check: ensure path is within the designated artwork directory
      if (!p.isWithin(canonicalDir, canonicalPath)) {
        Logger.warning(
          'ArtworkRepository: blocked deletion of file outside artwork directory: $path',
        );
        return false;
      }

      final file = File(canonicalPath);
      if (await file.exists()) {
        await file.delete();
        Logger.info('ArtworkRepository: deleted artwork: $canonicalPath');
        return true;
      }
      return false;
    } catch (e, st) {
      Logger.error(
        'ArtworkRepository: failed to delete artwork: $path',
        'artwork_repository',
        e,
        st,
      );
      return false;
    }
  }

  /// Checks if artwork exists at the given path.
  Future<bool> artworkExists(String? path) async {
    if (path == null || path.isEmpty) return false;

    try {
      final dir = await _artDir;
      final canonicalDir = p.canonicalize(dir.path);
      final canonicalPath = p.canonicalize(path);

      // Security check: ensure path is within the designated artwork directory
      if (!p.isWithin(canonicalDir, canonicalPath)) {
        Logger.warning(
          'ArtworkRepository: blocked access to file outside artwork directory: $path',
        );
        return false;
      }

      return File(canonicalPath).exists();
    } catch (e) {
      return false;
    }
  }

  /// Cleans up unused artwork files.
  /// NOTE: This should be called with care, as it scans the database for all used artwork paths.
  Future<int> cleanupUnusedArtwork() async {
    try {
      final dir = await _artDir;
      if (!await dir.exists()) return 0;

      final db = await _db.database;

      // Get all artwork paths from various tables
      final trackResults = await db.query('tracks', columns: ['cover_art_path']);
      final albumResults = await db.query('albums', columns: ['cover_art_path']);
      final artistResults = await db.query('artists', columns: ['cover_art_path']);
      final playlistResults = await db.query('playlists', columns: ['cover_art_path']);

      final usedPaths = <String>{};
      for (final row in trackResults) {
        if (row['cover_art_path'] != null) {
          usedPaths.add(row['cover_art_path'] as String);
        }
      }
      for (final row in albumResults) {
        if (row['cover_art_path'] != null) {
          usedPaths.add(row['cover_art_path'] as String);
        }
      }
      for (final row in artistResults) {
        if (row['cover_art_path'] != null) {
          usedPaths.add(row['cover_art_path'] as String);
        }
      }
      for (final row in playlistResults) {
        if (row['cover_art_path'] != null) {
          usedPaths.add(row['cover_art_path'] as String);
        }
      }

      int deletedCount = 0;
      await for (final file in dir.list()) {
        if (file is File && !usedPaths.contains(file.path)) {
          await file.delete();
          deletedCount++;
        }
      }

      Logger.info('ArtworkRepository: cleanup complete. Deleted $deletedCount unused artwork files.');
      return deletedCount;
    } catch (e, st) {
      Logger.error('ArtworkRepository: cleanup failed', 'artwork_repository', e, st);
      return 0;
    }
  }
}

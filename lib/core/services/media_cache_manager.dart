import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../logger.dart';
import '../../features/metadata/repositories/artwork_repository.dart';

/// Service for managing media cache (artwork, temporary files).
/// Handles disk space monitoring and cleanup of old/unused files.
class MediaCacheManager {
  static final MediaCacheManager _instance = MediaCacheManager._internal();
  factory MediaCacheManager() => _instance;
  MediaCacheManager._internal();

  final ArtworkRepository _artworkRepo = ArtworkRepository();

  /// Maximum cache size in bytes (e.g., 500 MB).
  static const int maxCacheSizeBytes = 500 * 1024 * 1024;

  /// Expiration period for temporary files (e.g., 30 days).
  static const Duration cacheExpiration = Duration(days: 30);

  /// Performs a full cache cleanup.
  /// 1. Deletes unused artwork from the database perspective.
  /// 2. Deletes expired temporary files.
  /// 3. Enforces cache size limits by deleting oldest files if necessary.
  Future<void> performMaintenance() async {
    try {
      Logger.info('MediaCacheManager: starting maintenance...');

      // 1. Cleanup unused artwork
      final deletedArtCount = await _artworkRepo.cleanupUnusedArtwork();
      Logger.info('MediaCacheManager: cleaned up $deletedArtCount unused artwork files');

      // 2. Cleanup expired temp files
      final deletedTempCount = await _cleanupExpiredTempFiles();
      Logger.info('MediaCacheManager: cleaned up $deletedTempCount expired temp files');

      // 3. Enforce cache size limit
      await _enforceCacheSizeLimit();

      // 4. Remove orphaned temp files in subdirectories
      await _cleanupOrphanedTempFiles();

      Logger.info('MediaCacheManager: maintenance complete');
    } catch (e, st) {
      Logger.error('MediaCacheManager: maintenance failed', 'media_cache_manager', e, st);
    }
  }

  /// Cleans up expired files in the temporary directory.
  Future<int> _cleanupExpiredTempFiles() async {
    int deletedCount = 0;
    try {
      final tempDir = await getTemporaryDirectory();
      if (!await tempDir.exists()) return 0;

      final now = DateTime.now();
      await for (final file in tempDir.list(recursive: true)) {
        if (file is File) {
          final lastModified = await file.lastModified();
          if (now.difference(lastModified) > cacheExpiration) {
            await file.delete();
            deletedCount++;
          }
        }
      }
    } catch (e) {
      Logger.warning('MediaCacheManager: failed to cleanup expired temp files — $e');
    }
    return deletedCount;
  }

  /// Enforces the maximum cache size limit by deleting the oldest files.
  Future<void> _enforceCacheSizeLimit() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final artDir = Directory('${appDir.path}/mudoo_art');
      if (!await artDir.exists()) return;

      final files = <File>[];
      int currentSize = 0;

      await for (final entity in artDir.list()) {
        if (entity is File) {
          files.add(entity);
          currentSize += await entity.length();
        }
      }

      if (currentSize <= maxCacheSizeBytes) return;

      Logger.info('MediaCacheManager: cache size ($currentSize bytes) exceeds limit ($maxCacheSizeBytes bytes). Cleaning up oldest files...');

      // Sort by last modified (oldest first)
      files.sort((a, b) => a.lastModifiedSync().compareTo(b.lastModifiedSync()));

      for (final file in files) {
        if (currentSize <= maxCacheSizeBytes) break;
        final size = await file.length();
        await file.delete();
        currentSize -= size;
      }
    } catch (e) {
      Logger.warning('MediaCacheManager: failed to enforce cache size limit — $e');
    }
  }

  /// Cleans up any files in temp that are not being accessed.
  Future<void> _cleanupOrphanedTempFiles() async {
    try {
      final tempDir = await getTemporaryDirectory();
      if (!await tempDir.exists()) return;

      final now = DateTime.now();
      await for (final entity in tempDir.list(recursive: true)) {
        if (entity is File) {
          final stats = await entity.stat();
          // If not accessed for more than 7 days, it's likely orphaned
          if (now.difference(stats.accessed) > const Duration(days: 7)) {
            await entity.delete();
          }
        }
      }
    } catch (e) {
      Logger.warning('MediaCacheManager: failed to cleanup orphaned temp files — $e');
    }
  }

  /// Clears all cached files (artwork and temporary files).
  Future<void> clearAllCache() async {
    try {
      Logger.info('MediaCacheManager: clearing all cache...');

      // Delete mudoo_art directory contents
      final appDir = await getApplicationDocumentsDirectory();
      final artDir = Directory('${appDir.path}/mudoo_art');
      if (await artDir.exists()) {
        await for (final entity in artDir.list()) {
          if (entity is File) {
            await entity.delete();
          } else if (entity is Directory) {
            await entity.delete(recursive: true);
          }
        }
      }

      // Delete temporary directory contents
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list()) {
          if (entity is File) {
            await entity.delete();
          } else if (entity is Directory) {
            await entity.delete(recursive: true);
          }
        }
      }

      Logger.info('MediaCacheManager: cleared all cache successfully');
    } catch (e, st) {
      Logger.error('MediaCacheManager: failed to clear all cache', 'media_cache_manager', e, st);
    }
  }

  /// Gets the total size of the media cache in bytes.
  Future<int> getTotalCacheSize() async {
    int totalSize = 0;
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final artDir = Directory('${appDir.path}/mudoo_art');
      if (await artDir.exists()) {
        await for (final entity in artDir.list()) {
          if (entity is File) totalSize += await entity.length();
        }
      }

      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list(recursive: true)) {
          if (entity is File) totalSize += await entity.length();
        }
      }
    } catch (_) {}
    return totalSize;
  }
}

// cspell:disable
import 'dart:io';
import 'dart:math';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/logger.dart';
import '../core/database/database_service.dart';
import 'database_service.dart';

/// ================================================================
/// ARTWORK CLEANUP SERVICE — supprime les covers orphelines
/// ================================================================
///
/// Scanne le répertoire `covers/` et supprime les fichiers JPEG/PNG
/// qui ne sont référencés ni par :
///   - `artwork_covers.cover_path`  (MudooDatabase — covers custom)
///   - `tracks.album_art_path`      (DatabaseService — art embarqué)
///
/// Exécution hebdomadaire max (SharedPreferences timestamp).
/// Toujours asynchrone, jamais bloquant sur le main thread.
///
/// Stratégie de suppression :
///   covers/orphelin → covers/trash/ (immédiat)
///   covers/trash/* > 30 jours → suppression définitive
///
/// Avantage : restauration possible en bêta si suppression accidentelle.
class ArtworkCleanupService {
  // ── Singleton ─────────────────────────────────────────────
  static final ArtworkCleanupService _instance =
      ArtworkCleanupService._internal();
  factory ArtworkCleanupService() => _instance;
  ArtworkCleanupService._internal();

  static const String _prefKey        = 'artwork_cleanup_last_run';
  static const Duration _minInterval  = Duration(days: 7);
  static const Duration _trashRetention = Duration(days: 30);

  final _mudooDb = MudooDatabase();

  // ── API publique ──────────────────────────────────────────

  /// Run cleanup only if the last run was more than 7 days ago.
  /// Safe to call at every app startup.
  Future<void> runIfNeeded() async {
    try {
      final prefs   = await SharedPreferences.getInstance();
      final lastRun = prefs.getInt(_prefKey) ?? 0;
      final now     = DateTime.now().millisecondsSinceEpoch;

      if (now - lastRun < _minInterval.inMilliseconds) return;

      final deleted = await runCleanup();
      await prefs.setInt(_prefKey, now);

      if (deleted > 0) {
        Logger.info('ArtworkCleanupService: deleted $deleted orphaned cover(s)');
      }
    } catch (e) {
      Logger.error('ArtworkCleanupService.runIfNeeded: $e');
    }
  }

  /// Force a full cleanup regardless of schedule.
  /// Orphaned files are moved to `covers/trash/` (not deleted immediately).
  /// Trash files older than [_trashRetention] are permanently deleted.
  /// Returns the total number of files actioned (trashed + purged).
  Future<int> runCleanup() async {
    final appDir    = await getApplicationDocumentsDirectory();
    final coversDir = Directory('${appDir.path}/covers');
    if (!coversDir.existsSync()) return 0;

    final trashDir  = Directory('${appDir.path}/covers/trash');
    if (!trashDir.existsSync()) trashDir.createSync(recursive: true);

    // 1. Collect all referenced cover paths ──────────────────
    final referenced = await _collectReferencedPaths();

    // 2. Move unreferenced covers → trash (soft delete) ──────
    int trashed = 0;
    final entities = coversDir.listSync(recursive: false, followLinks: false);

    for (final entity in entities) {
      if (entity is! File) { continue; }
      final ext = entity.path.toLowerCase();
      if (!ext.endsWith('.jpg') &&
          !ext.endsWith('.jpeg') &&
          !ext.endsWith('.png') &&
          !ext.endsWith('.webp')) { continue; }

      if (!referenced.contains(entity.path)) {
        try {
          final name     = entity.path.split(Platform.pathSeparator).last;
          final destPath = '${trashDir.path}${Platform.pathSeparator}$name';
          await entity.rename(_uniquePath(destPath));
          trashed++;
        } catch (e) {
          Logger.error('ArtworkCleanupService: cannot trash ${entity.path}: $e');
        }
      }
    }
    if (trashed > 0) {
      Logger.info('ArtworkCleanupService: moved $trashed orphaned cover(s) to trash');
    }

    // 3. Purge trash files older than 30 days ────────────────
    final purged = await _purgeTrash(trashDir);

    return trashed + purged;
  }

  /// Permanently deletes trash files older than [_trashRetention].
  Future<int> _purgeTrash(Directory trashDir) async {
    int purged = 0;
    final cutoff = DateTime.now().subtract(_trashRetention);

    if (!trashDir.existsSync()) return 0;
    final entities = trashDir.listSync(recursive: false, followLinks: false);

    for (final entity in entities) {
      if (entity is! File) { continue; }
      try {
        final stat = await entity.stat();
        if (stat.modified.isBefore(cutoff)) {
          await entity.delete();
          purged++;
        }
      } catch (e) {
        Logger.error('ArtworkCleanupService._purgeTrash: cannot delete ${entity.path}: $e');
      }
    }
    if (purged > 0) {
      Logger.info('ArtworkCleanupService: purged $purged file(s) from trash (>30 days)');
    }
    return purged;
  }

  /// Returns a unique path by appending a suffix if the target already exists.
  String _uniquePath(String path) {
    if (!File(path).existsSync()) return path;
    final dot  = path.lastIndexOf('.');
    final base = dot >= 0 ? path.substring(0, dot) : path;
    final ext  = dot >= 0 ? path.substring(dot) : '';
    final tag  = Random().nextInt(999999).toString().padLeft(6, '0');
    return '${base}_$tag$ext';
  }

  // ── Private ───────────────────────────────────────────────

  Future<Set<String>> _collectReferencedPaths() async {
    final paths = <String>{};

    // Source 1 — user custom covers (MudooDatabase / artwork_covers)
    try {
      final db = await _mudooDb.database;
      final rows = await db.query('artwork_covers');
      for (final row in rows) {
        final p = row['cover_path'] as String?;
        if (p != null && p.isNotEmpty) paths.add(p);
      }
    } catch (e) {
      Logger.error('ArtworkCleanupService._collectReferencedPaths (artwork_covers): $e');
    }

    // Source 2 — embedded / fetched art (DatabaseService / tracks)
    try {
      final db = DatabaseService().getDatabase();
      if (db != null) {
        final rows = await db.query(
          'tracks',
          columns: ['album_art_path'],
          where: 'album_art_path IS NOT NULL',
        );
        for (final row in rows) {
          final p = row['album_art_path'] as String?;
          if (p != null && p.isNotEmpty) paths.add(p);
        }
      }
    } catch (e) {
      Logger.error('ArtworkCleanupService._collectReferencedPaths (tracks): $e');
    }

    return paths;
  }
}

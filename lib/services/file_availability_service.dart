import 'dart:io';

import '../core/logger.dart';

/// ============================================================
/// FILE AVAILABILITY — non-destructive availability model (LOT G)
///
/// Classifies whether the file behind a track path can actually
/// be opened. Never deletes, renames, or rewrites anything.
///
/// Statuses:
/// - available        : file exists and opens for reading
/// - missing          : definitively absent (ENOENT / not found)
/// - permissionDenied : present but unreadable (EACCES / EPERM)
/// - unknown          : could not be determined (FS error, etc.)
/// ============================================================

enum FileAvailability {
  available('available'),
  missing('missing'),
  permissionDenied('permission_denied'),
  unknown('unknown');

  const FileAvailability(this.value);
  final String value;

  static FileAvailability fromDbValue(String? value) {
    for (final v in FileAvailability.values) {
      if (v.value == value) return v;
    }
    return FileAvailability.unknown;
  }
}

class FileAvailabilityService {
  const FileAvailabilityService();

  /// Classifies [path].
  ///
  /// [typeOf] / [readable] are injectable so tests can simulate the
  /// filesystem without touching disk.
  Future<FileAvailability> check(
    String path, {
    Future<FileSystemEntityType> Function(String path)? typeOf,
    Future<bool> Function(String path)? readable,
  }) async {
    if (path.isEmpty) return FileAvailability.unknown;

    final typeOfFn = typeOf ?? _defaultTypeOf;
    final readableFn = readable ?? _defaultReadable;

    try {
      final type = await typeOfFn(path);
      if (type == FileSystemEntityType.notFound) {
        return FileAvailability.missing;
      }
      if (type != FileSystemEntityType.file) {
        return FileAvailability.unknown;
      }
    } on FileSystemException catch (e) {
      // Missing file vs denied access must stay distinct — a
      // permission error must NEVER be reported as missing.
      final code = e.osError?.errorCode;
      if (code == 2 /* ENOENT */ || code == 3 /* ESRCH-ish */ ) {
        return FileAvailability.missing;
      }
      if (code == 13 /* EACCES */ || code == 1 /* EPERM */ ) {
        return FileAvailability.permissionDenied;
      }
      Logger.error('FileAvailability.check error: $e');
      return FileAvailability.unknown;
    } catch (e) {
      Logger.error('FileAvailability.check error: $e');
      return FileAvailability.unknown;
    }

    try {
      final ok = await readableFn(path);
      return ok
          ? FileAvailability.available
          : FileAvailability.permissionDenied;
    } catch (e) {
      Logger.error('FileAvailability.check read error: $e');
      return FileAvailability.permissionDenied;
    }
  }

  Future<FileSystemEntityType> _defaultTypeOf(String path) =>
      FileSystemEntity.type(path);

  Future<bool> _defaultReadable(String path) async {
    final file = File(path);
    if (!await file.exists()) return false;
    // Open + read 1 byte to prove the file is actually readable —
    // exists() alone does not guarantee decode/open rights.
    final raf = await file.open(mode: FileMode.read);
    try {
      await raf.read(1);
      return true;
    } finally {
      await raf.close();
    }
  }

  /// Builds the SQL update applied by [TrackDao.setAvailability].
  /// Pure helper kept for tests — does not touch the database.
  static String availabilityUpdateSql() =>
      'UPDATE tracks SET file_availability = ? WHERE id = ?';
}

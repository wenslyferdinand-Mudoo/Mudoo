import 'dart:io';

import 'package:sqflite/sqflite.dart';

import 'schema_compatibility.dart';

/// Outcome of a strictly read-only inspection of an existing SQLite file.
///
/// This is diagnostic only: no outcome authorizes migrations or writes.
enum DatabasePreflightStatus { missing, inspected, unreadable }

class DatabasePreflightResult {
  const DatabasePreflightResult({
    required this.status,
    this.schema,
    this.userVersion,
    this.error,
  });

  final DatabasePreflightStatus status;
  final DatabaseSchemaInspection? schema;
  final int? userVersion;
  final String? error;

  bool get requiresManualReview =>
      status != DatabasePreflightStatus.inspected ||
      schema == null ||
      schema!.profile == DatabaseSchemaProfile.unknown ||
      schema!.profile == DatabaseSchemaProfile.empty;
}

/// Performs a read-only preflight before any versioned/writable open.
///
/// Important:
/// - Checks existence before opening (read-only open does not create a file).
/// - Uses [openReadOnlyDatabase], never supplies a schema version or migration
///   callbacks, and disables sqflite's shared-instance cache.
/// - Reads SQLite user_version and table/column metadata only.
/// - Always closes the inspection handle.
/// - Never creates, upgrades, repairs, renames, copies, or deletes a database.
///
/// A recognized profile is not, by itself, authorization to migrate or write.
class DatabasePreflight {
  DatabasePreflight({
    Future<bool> Function(String path)? fileExists,
    Future<Database> Function(String path)? openReadOnly,
  }) : _fileExists = fileExists ?? _defaultFileExists,
       _openReadOnly = openReadOnly ?? _defaultOpenReadOnly;

  final Future<bool> Function(String path) _fileExists;
  final Future<Database> Function(String path) _openReadOnly;

  static Future<bool> _defaultFileExists(String path) =>
      File(path).exists();

  static Future<Database> _defaultOpenReadOnly(String path) =>
      openReadOnlyDatabase(path, singleInstance: false);

  Future<DatabasePreflightResult> inspectExistingDatabase(String path) async {
    final exists = await _fileExists(path);
    if (!exists) {
      return const DatabasePreflightResult(
        status: DatabasePreflightStatus.missing,
      );
    }

    Database? db;
    try {
      db = await _openReadOnly(path);
      final versionRows = await db.rawQuery('PRAGMA user_version');
      if (versionRows.isEmpty || versionRows.first.values.isEmpty) {
        throw StateError('SQLite did not return PRAGMA user_version.');
      }
      final rawVersion = versionRows.first.values.first;
      if (rawVersion is! int) {
        throw StateError('Unexpected SQLite user_version value: $rawVersion');
      }

      final schema = await DatabaseSchemaCompatibility.inspect(db);
      return DatabasePreflightResult(
        status: DatabasePreflightStatus.inspected,
        schema: schema,
        userVersion: rawVersion,
      );
    } catch (error) {
      return DatabasePreflightResult(
        status: DatabasePreflightStatus.unreadable,
        error: error.toString(),
      );
    } finally {
      await db?.close();
    }
  }
}

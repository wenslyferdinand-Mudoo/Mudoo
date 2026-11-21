import 'dart:io';

import 'package:sqflite/sqflite.dart';

import 'schema_compatibility.dart';

/// Outcome of a strictly read-only inspection of an existing SQLite file.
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

  /// A preflight result is evidence only; it never authorizes a migration.
  bool get requiresManualReview => true;
}

/// Performs diagnostic inspection only; it never creates or mutates a DB.
///
/// The file is opened read-only, without a schema version or callbacks. A
/// missing, corrupt, unknown, or partially recognized database is never
/// promoted to an empty/fresh-install state by this class.
class DatabasePreflight {
  DatabasePreflight({
    Future<bool> Function(String path)? fileExists,
    Future<Database> Function(String path)? openReadOnly,
  }) : _fileExists = fileExists ?? _defaultFileExists,
       _openReadOnly = openReadOnly ?? _defaultOpenReadOnly;

  final Future<bool> Function(String path) _fileExists;
  final Future<Database> Function(String path) _openReadOnly;

  static Future<bool> _defaultFileExists(String path) => File(path).exists();

  static Future<Database> _defaultOpenReadOnly(String path) =>
      openReadOnlyDatabase(path, singleInstance: false);

  Future<DatabasePreflightResult> inspectExistingDatabase(String path) async {
    Database? db;
    DatabasePreflightResult? result;
    String? failure;

    try {
      final exists = await _fileExists(path);
      if (!exists) {
        return const DatabasePreflightResult(
          status: DatabasePreflightStatus.missing,
        );
      }

      db = await _openReadOnly(path);
      final versionRows = await db.rawQuery('PRAGMA user_version');
      if (versionRows.isEmpty || versionRows.first.isEmpty) {
        throw StateError('SQLite did not return PRAGMA user_version.');
      }

      final rawVersion = versionRows.first.values.first;
      if (rawVersion is! int) {
        throw StateError('Unexpected SQLite user_version value: $rawVersion');
      }

      final schema = await DatabaseSchemaCompatibility.inspect(db);
      result = DatabasePreflightResult(
        status: DatabasePreflightStatus.inspected,
        schema: schema,
        userVersion: rawVersion,
      );
    } catch (error) {
      failure = 'Preflight inspection failed: $error';
    } finally {
      if (db != null) {
        try {
          await db.close();
        } catch (closeError) {
          failure = [
            if (failure != null) failure,
            'Closing the read-only SQLite handle failed: $closeError',
          ].join('\n');
        }
      }
    }

    if (failure != null) {
      return DatabasePreflightResult(
        status: DatabasePreflightStatus.unreadable,
        schema: result?.schema,
        userVersion: result?.userVersion,
        error: failure,
      );
    }

    return result ??
        const DatabasePreflightResult(
          status: DatabasePreflightStatus.unreadable,
          error: 'Preflight ended without an inspection result.',
        );
  }
}

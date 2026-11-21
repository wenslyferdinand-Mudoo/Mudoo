import 'package:sqflite/sqflite.dart';

/// Read-only schema classification for the SQLite consolidation in Issue #13.
/// Unknown/partial layouts must be handled explicitly, never guessed.
///
/// IMPORTANT: these profiles are preliminary source-level signatures, not
/// authorization to migrate, upgrade, or write to a database. A complete
/// fingerprint must also validate user_version, constraints, indexes,
/// triggers, and FTS definitions before any runtime decision is made.
enum DatabaseSchemaProfile { empty, canonicalV2, legacyMigrationV1, unknown }

class DatabaseSchemaInspection {
  const DatabaseSchemaInspection({
    required this.profile,
    required this.tableColumns,
  });

  final DatabaseSchemaProfile profile;
  final Map<String, Set<String>> tableColumns;
}

class DatabaseSchemaCompatibility {
  static const _canonicalTracks = {
    'id',
    'path',
    'title',
    'duration_ms',
    'file_hash',
    'date_added',
    'date_modified',
    'cover_art_path',
  };

  static const _canonicalPlaylists = {
    'id',
    'name',
    'type',
    'date_created',
    'date_modified',
  };

  static const _legacyTracks = {
    'id',
    'path',
    'title',
    'duration_ms',
    'album_art_path',
  };

  static const _legacyPlaylists = {
    'id',
    'name',
    'cover_url',
    'is_system',
    'created_at',
    'updated_at',
  };

  /// Recognizes preliminary core V2 and DAO MigrationV1 column signatures.
  ///
  /// This does not identify the separate historical DatabaseService schema.
  /// Additional columns/tables are allowed; partial/mixed signatures are
  /// unknown. A recognized profile is diagnostic only, not a safety gate.
  static DatabaseSchemaProfile classify(
    Map<String, Set<String>> tableColumns,
  ) {
    if (tableColumns.isEmpty) return DatabaseSchemaProfile.empty;

    final tracks = tableColumns['tracks'] ?? const <String>{};
    final playlists = tableColumns['playlists'] ?? const <String>{};

    if (tracks.containsAll(_canonicalTracks) &&
        playlists.containsAll(_canonicalPlaylists)) {
      return DatabaseSchemaProfile.canonicalV2;
    }

    if (tracks.containsAll(_legacyTracks) &&
        playlists.containsAll(_legacyPlaylists)) {
      return DatabaseSchemaProfile.legacyMigrationV1;
    }

    return DatabaseSchemaProfile.unknown;
  }

  /// Inspects table/column signatures without changing the database.
  static Future<DatabaseSchemaInspection> inspect(Database db) async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master "
      "WHERE type='table' AND name NOT LIKE 'sqlite_%'",
    );

    final columns = <String, Set<String>>{};
    for (final row in rows) {
      final name = row['name'] as String;
      final escapedName = name.replaceAll('"', '""');
      final info = await db.rawQuery('PRAGMA table_info("$escapedName")');
      columns[name] = info.map((column) => column['name'] as String).toSet();
    }

    return DatabaseSchemaInspection(
      profile: classify(columns),
      tableColumns: columns,
    );
  }
}

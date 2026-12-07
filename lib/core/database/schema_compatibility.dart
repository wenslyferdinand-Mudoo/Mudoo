import 'package:sqflite/sqflite.dart';

/// Diagnostic classification only. These signatures are not migration gates.
enum DatabaseSchemaProfile {
  empty,
  canonicalCoreV2Signature,
  legacyDaoV1CoreSignature,
  sqliteHelperV2CoreSignature,
  mediaIndexV1CoreSignature,
  unknown,
}

/// A user-defined object recorded by SQLite's schema catalog.
class DatabaseSchemaObject {
  const DatabaseSchemaObject({
    required this.type,
    required this.name,
    required this.tableName,
    this.sql,
  });

  final String type;
  final String name;
  final String tableName;
  final String? sql;
}

/// Read-only structural snapshot. This is evidence for human review, not
/// authorization to migrate or to select a canonical database.
class DatabaseSchemaInspection {
  const DatabaseSchemaInspection({
    required this.profile,
    required this.userVersion,
    required this.tableColumns,
    required this.schemaObjects,
    required this.foreignKeysByTable,
  });

  final DatabaseSchemaProfile profile;
  final int userVersion;
  final Map<String, Set<String>> tableColumns;
  final List<DatabaseSchemaObject> schemaObjects;
  final Map<String, List<Map<String, Object?>>> foreignKeysByTable;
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


  static const _sqliteHelperHistory = {
    'id', 'song_id', 'song_title', 'artist', 'duration_seconds', 'timestamp',
  };
  static const _sqliteHelperLyrics = {
    'id', 'song_id', 'content', 'format', 'is_synced', 'source',
    'created_at', 'is_user_edited',
  };
  static const _sqliteHelperFingerprints = {
    'id', 'song_id', 'file_hash', 'fingerprint_data', 'recorded_at',
    'is_identified',
  };
  static const _mediaIndexTracks = {
    'id', 'path', 'file_hash', 'indexed_at', 'last_modified',
    'file_extension', 'file_size_bytes',
  };
  static const _mediaIndexHashes = {'file_hash', 'track_id', 'path'};

  /// Recognizes only preliminary core column signatures.
  ///
  /// It deliberately does not infer a complete historical schema from a
  /// partial set of columns. Additional tables/columns are retained in the
  /// snapshot but do not strengthen this classification. A recognized
  /// signature is diagnostic only: user_version, constraints, indexes,
  /// triggers, FTS definitions, and foreign keys still require review.
  static DatabaseSchemaProfile classify(
    Map<String, Set<String>> tableColumns,
  ) {
    if (tableColumns.isEmpty) return DatabaseSchemaProfile.empty;

    final tracks = tableColumns['tracks'] ?? const <String>{};
    final playlists = tableColumns['playlists'] ?? const <String>{};

    final helperHistory = tableColumns['listening_history'] ?? const <String>{};
    final helperLyrics = tableColumns['lyrics'] ?? const <String>{};
    final helperFingerprints =
        tableColumns['audio_fingerprints'] ?? const <String>{};
    if (helperHistory.containsAll(_sqliteHelperHistory) &&
        helperLyrics.containsAll(_sqliteHelperLyrics) &&
        helperFingerprints.containsAll(_sqliteHelperFingerprints) &&
        tableColumns.containsKey('recognition_queue') &&
        tableColumns.containsKey('enrichment_queue') &&
        tableColumns.containsKey('wrapped_snapshots') &&
        tableColumns.containsKey('smart_playlists') &&
        tableColumns.containsKey('dj_sessions') &&
        tableColumns.containsKey('share_packages') &&
        tableColumns.containsKey('lyric_lines') &&
        tableColumns.containsKey('lyrics_fts')) {
      return DatabaseSchemaProfile.sqliteHelperV2CoreSignature;
    }

    final mediaTracks = tableColumns['media_tracks'] ?? const <String>{};
    final mediaHashes = tableColumns['media_hashes'] ?? const <String>{};
    if (mediaTracks.containsAll(_mediaIndexTracks) &&
        mediaHashes.containsAll(_mediaIndexHashes) &&
        tableColumns.containsKey('media_tracks_fts') &&
        tableColumns.containsKey('duplicate_groups') &&
        tableColumns.containsKey('duplicate_group_tracks')) {
      return DatabaseSchemaProfile.mediaIndexV1CoreSignature;
    }

    if (tracks.containsAll(_canonicalTracks) &&
        playlists.containsAll(_canonicalPlaylists)) {
      return DatabaseSchemaProfile.canonicalCoreV2Signature;
    }

    if (tracks.containsAll(_legacyTracks) &&
        playlists.containsAll(_legacyPlaylists)) {
      return DatabaseSchemaProfile.legacyDaoV1CoreSignature;
    }

    return DatabaseSchemaProfile.unknown;
  }

  /// Captures user_version, table columns, SQLite object definitions, and
  /// foreign-key declarations using read-only queries only.
  static Future<DatabaseSchemaInspection> inspect(Database db) async {
    final versionRows = await db.rawQuery('PRAGMA user_version');
    if (versionRows.isEmpty || versionRows.first.isEmpty) {
      throw StateError('SQLite did not return PRAGMA user_version.');
    }
    final rawVersion = versionRows.first.values.first;
    if (rawVersion is! int) {
      throw StateError('Unexpected SQLite user_version value: $rawVersion');
    }

    final objectRows = await db.rawQuery(
      'SELECT type, name, tbl_name, sql FROM sqlite_master '
      'WHERE name NOT LIKE \'sqlite_%\' ORDER BY type, name',
    );

    final objects = <DatabaseSchemaObject>[];
    final columns = <String, Set<String>>{};
    final foreignKeys = <String, List<Map<String, Object?>>>{};

    for (final row in objectRows) {
      final type = row['type'] as String;
      final name = row['name'] as String;
      final tableName = row['tbl_name'] as String;
      final sql = row['sql'] as String?;

      objects.add(
        DatabaseSchemaObject(
          type: type,
          name: name,
          tableName: tableName,
          sql: sql,
        ),
      );

      if (type != 'table') continue;

      final escapedName = name.replaceAll('"', '""');
      final info = await db.rawQuery('PRAGMA table_info("$escapedName")');
      columns[name] = info
          .map((column) => column['name'] as String)
          .toSet();

      final fkRows = await db.rawQuery(
        'PRAGMA foreign_key_list("$escapedName")',
      );
      if (fkRows.isNotEmpty) {
        foreignKeys[name] = fkRows
            .map((entry) => Map<String, Object?>.from(entry))
            .toList(growable: false);
      }
    }

    return DatabaseSchemaInspection(
      // A database containing user-defined views but no tables is not an
      // empty database. Keep it unknown instead of suggesting a fresh install.
      profile: columns.isEmpty && objects.isNotEmpty
          ? DatabaseSchemaProfile.unknown
          : classify(columns),
      userVersion: rawVersion,
      tableColumns: columns,
      schemaObjects: objects,
      foreignKeysByTable: foreignKeys,
    );
  }
}

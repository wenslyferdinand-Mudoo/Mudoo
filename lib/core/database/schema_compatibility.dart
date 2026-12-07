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
  static const _sqliteHelperPlaylists = {
    'id', 'name', 'created_at', 'updated_at',
  };
  static const _sqliteHelperPlaylistSongs = {
    'playlist_id', 'song_id', 'position',
  };
  static const _sqliteHelperFavorites = {'song_id', 'added_at'};
  static const _sqliteHelperLyrics = {
    'id', 'song_id', 'content', 'format', 'is_synced', 'source',
    'created_at', 'is_user_edited',
  };
  static const _sqliteHelperLyricLines = {
    'id', 'lyrics_id', 'timestamp_ms', 'text',
  };
  static const _sqliteHelperFingerprints = {
    'id', 'song_id', 'file_hash', 'fingerprint_data', 'recorded_at',
    'is_identified', 'identified_title', 'identified_artist', 'identified_album',
  };
  static const _sqliteHelperRecognitionQueue = {
    'id', 'fingerprint_id', 'audio_clip_path', 'attempts', 'last_attempt',
    'status',
  };
  static const _sqliteHelperEnrichmentQueue = {
    'id', 'song_id', 'fields_needed', 'attempts', 'status', 'created_at',
  };
  static const _sqliteHelperWrappedSnapshots = {
    'id', 'year', 'data_json', 'generated_at',
  };
  static const _sqliteHelperSmartPlaylists = {
    'id', 'name', 'rule_type', 'params_json', 'is_auto_refresh',
    'created_at', 'updated_at',
  };
  static const _sqliteHelperDjSessions = {
    'id', 'seed_track_id', 'queue_json', 'created_at', 'is_active',
  };
  static const _sqliteHelperSharePackages = {
    'id', 'package_path', 'content_type', 'content_json', 'created_at',
    'expires_at',
  };
  static const _sqliteHelperLyricsFts = {'song_id', 'content'};

  static const _mediaIndexTracks = {
    'id', 'path', 'title', 'artist', 'album', 'album_artist', 'genre',
    'composer', 'year', 'duration_ms', 'track_number', 'disc_number',
    'bitrate', 'sample_rate', 'file_size_bytes', 'file_extension',
    'mime_type', 'last_modified', 'indexed_at', 'media_type', 'index_status',
    'file_hash', 'content_hash', 'fingerprint', 'has_embedded_art',
    'has_embedded_lyrics', 'is_metadata_complete',
  };
  static const _mediaIndexFts = {
    'id', 'title', 'artist', 'album', 'genre', 'composer',
  };
  static const _mediaIndexHashes = {'file_hash', 'track_id', 'path'};
  static const _mediaIndexDuplicateGroups = {'id', 'reason', 'created_at'};
  static const _mediaIndexDuplicateGroupTracks = {'group_id', 'track_id'};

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

    final helperSignatures = <String, Set<String>>{
      'listening_history': _sqliteHelperHistory,
      'playlists': _sqliteHelperPlaylists,
      'playlist_songs': _sqliteHelperPlaylistSongs,
      'favorites': _sqliteHelperFavorites,
      'lyrics': _sqliteHelperLyrics,
      'lyric_lines': _sqliteHelperLyricLines,
      'audio_fingerprints': _sqliteHelperFingerprints,
      'recognition_queue': _sqliteHelperRecognitionQueue,
      'enrichment_queue': _sqliteHelperEnrichmentQueue,
      'wrapped_snapshots': _sqliteHelperWrappedSnapshots,
      'smart_playlists': _sqliteHelperSmartPlaylists,
      'dj_sessions': _sqliteHelperDjSessions,
      'share_packages': _sqliteHelperSharePackages,
      'lyrics_fts': _sqliteHelperLyricsFts,
    };
    final hasCompleteHelperSignature = helperSignatures.entries.every(
      (entry) =>
          (tableColumns[entry.key] ?? const <String>{}).containsAll(entry.value),
    );
    if (hasCompleteHelperSignature) {
      return DatabaseSchemaProfile.sqliteHelperV2CoreSignature;
    }

    final mediaSignatures = <String, Set<String>>{
      'media_tracks': _mediaIndexTracks,
      'media_tracks_fts': _mediaIndexFts,
      'media_hashes': _mediaIndexHashes,
      'duplicate_groups': _mediaIndexDuplicateGroups,
      'duplicate_group_tracks': _mediaIndexDuplicateGroupTracks,
    };
    final hasCompleteMediaSignature = mediaSignatures.entries.every(
      (entry) =>
          (tableColumns[entry.key] ?? const <String>{}).containsAll(entry.value),
    );
    if (hasCompleteMediaSignature) {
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

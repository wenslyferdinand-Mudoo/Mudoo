import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/database/schema_compatibility.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  group('DatabaseSchemaCompatibility.classify', () {
    test('empty signature is empty', () {
      expect(
        DatabaseSchemaCompatibility.classify({}),
        DatabaseSchemaProfile.empty,
      );
    });

    test('recognizes the preliminary canonical core signature', () {
      expect(
        DatabaseSchemaCompatibility.classify({
          'tracks': {
            'id',
            'path',
            'title',
            'duration_ms',
            'file_hash',
            'date_added',
            'date_modified',
            'cover_art_path',
            'artist',
          },
          'playlists': {
            'id',
            'name',
            'type',
            'date_created',
            'date_modified',
            'description',
          },
          'settings': {'key', 'value'},
        }),
        DatabaseSchemaProfile.canonicalCoreV2Signature,
      );
    });

    test('recognizes the preliminary legacy DAO core signature', () {
      expect(
        DatabaseSchemaCompatibility.classify({
          'tracks': {
            'id',
            'path',
            'title',
            'duration_ms',
            'album_art_path',
            'artist',
            'album',
          },
          'playlists': {
            'id',
            'name',
            'cover_url',
            'is_system',
            'created_at',
            'updated_at',
            'description',
          },
        }),
        DatabaseSchemaProfile.legacyDaoV1CoreSignature,
      );
    });


    test('recognizes the complete SQLiteHelper V2 feature signature', () {
      expect(
        DatabaseSchemaCompatibility.classify(_sqliteHelperV2Signature()),
        DatabaseSchemaProfile.sqliteHelperV2CoreSignature,
      );
    });

    test('recognizes the complete MediaIndex V1 signature', () {
      expect(
        DatabaseSchemaCompatibility.classify(_mediaIndexV1Signature()),
        DatabaseSchemaProfile.mediaIndexV1CoreSignature,
      );
    });

    test('SQLiteHelper signature with a missing required history column stays unknown', () {
      final signature = _sqliteHelperV2Signature();
      signature['listening_history']!.remove('timestamp');
      expect(
        DatabaseSchemaCompatibility.classify(signature),
        DatabaseSchemaProfile.unknown,
      );
    });

    test('SQLiteHelper signature with an incomplete queue table stays unknown', () {
      final signature = _sqliteHelperV2Signature();
      signature['recognition_queue']!.remove('status');
      expect(
        DatabaseSchemaCompatibility.classify(signature),
        DatabaseSchemaProfile.unknown,
      );
    });

    test('MediaIndex signature with a missing required track column stays unknown', () {
      final signature = _mediaIndexV1Signature();
      signature['media_tracks']!.remove('file_size_bytes');
      expect(
        DatabaseSchemaCompatibility.classify(signature),
        DatabaseSchemaProfile.unknown,
      );
    });

    test('MediaIndex signature with an incomplete FTS table stays unknown', () {
      final signature = _mediaIndexV1Signature();
      signature['media_tracks_fts']!.remove('composer');
      expect(
        DatabaseSchemaCompatibility.classify(signature),
        DatabaseSchemaProfile.unknown,
      );
    });

    test('partial feature-store signatures remain unknown', () {
      expect(
        DatabaseSchemaCompatibility.classify({
          'media_tracks': {'id', 'path', 'file_hash'},
          'media_hashes': {'file_hash', 'track_id'},
        }),
        DatabaseSchemaProfile.unknown,
      );
    });

    test('partial or mixed layout is unknown', () {
      expect(
        DatabaseSchemaCompatibility.classify({
          'tracks': {'id', 'path', 'title'},
          'playlists': {'id', 'name', 'type'},
        }),
        DatabaseSchemaProfile.unknown,
      );
    });

    test('unrelated tables do not imply a supported database', () {
      expect(
        DatabaseSchemaCompatibility.classify({
          'settings': {'key', 'value'},
          'favorites': {'track_id'},
        }),
        DatabaseSchemaProfile.unknown,
      );
    });

    test('a partial canonical signature plus unrelated tables stays unknown',
        () {
      expect(
        DatabaseSchemaCompatibility.classify({
          'tracks': {
            'id',
            'path',
            'title',
            'duration_ms',
            'file_hash',
            'date_added',
            'date_modified',
          },
          'playlists': {'id', 'name', 'type'},
          'lyrics': {'id', 'track_id', 'plain_text'},
          'favorites': {'track_id'},
        }),
        DatabaseSchemaProfile.unknown,
      );
    });
  });

  group('DatabaseSchemaCompatibility.inspect', () {
    test('a database with a user-defined view but no tables is unknown',
        () async {
      final inspection = await DatabaseSchemaCompatibility.inspect(
        _ViewOnlyDatabase(),
      );

      expect(inspection.schemaObjects, hasLength(1));
      expect(inspection.schemaObjects.single.type, 'view');
      expect(inspection.tableColumns, isEmpty);
      expect(inspection.profile, DatabaseSchemaProfile.unknown);
    });
  });
}


Map<String, Set<String>> _sqliteHelperV2Signature() => {
  'listening_history': {
    'id', 'song_id', 'song_title', 'artist', 'duration_seconds', 'timestamp',
  },
  'playlists': {'id', 'name', 'created_at', 'updated_at'},
  'playlist_songs': {'playlist_id', 'song_id', 'position'},
  'favorites': {'song_id', 'added_at'},
  'lyrics': {
    'id', 'song_id', 'content', 'format', 'is_synced', 'source',
    'created_at', 'is_user_edited',
  },
  'lyric_lines': {'id', 'lyrics_id', 'timestamp_ms', 'text'},
  'audio_fingerprints': {
    'id', 'song_id', 'file_hash', 'fingerprint_data', 'recorded_at',
    'is_identified', 'identified_title', 'identified_artist', 'identified_album',
  },
  'recognition_queue': {
    'id', 'fingerprint_id', 'audio_clip_path', 'attempts', 'last_attempt',
    'status',
  },
  'enrichment_queue': {
    'id', 'song_id', 'fields_needed', 'attempts', 'status', 'created_at',
  },
  'wrapped_snapshots': {'id', 'year', 'data_json', 'generated_at'},
  'smart_playlists': {
    'id', 'name', 'rule_type', 'params_json', 'is_auto_refresh',
    'created_at', 'updated_at',
  },
  'dj_sessions': {
    'id', 'seed_track_id', 'queue_json', 'created_at', 'is_active',
  },
  'share_packages': {
    'id', 'package_path', 'content_type', 'content_json', 'created_at',
    'expires_at',
  },
  'lyrics_fts': {'song_id', 'content'},
};

Map<String, Set<String>> _mediaIndexV1Signature() => {
  'media_tracks': {
    'id', 'path', 'title', 'artist', 'album', 'album_artist', 'genre',
    'composer', 'year', 'duration_ms', 'track_number', 'disc_number',
    'bitrate', 'sample_rate', 'file_size_bytes', 'file_extension',
    'mime_type', 'last_modified', 'indexed_at', 'media_type', 'index_status',
    'file_hash', 'content_hash', 'fingerprint', 'has_embedded_art',
    'has_embedded_lyrics', 'is_metadata_complete',
  },
  'media_tracks_fts': {
    'id', 'title', 'artist', 'album', 'genre', 'composer',
  },
  'media_hashes': {'file_hash', 'track_id', 'path'},
  'duplicate_groups': {'id', 'reason', 'created_at'},
  'duplicate_group_tracks': {'group_id', 'track_id'},
};

class _ViewOnlyDatabase implements Database {
  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    if (sql == 'PRAGMA user_version') {
      return <Map<String, Object?>>[
        <String, Object?>{'user_version': 1},
      ];
    }
    if (sql.startsWith(
      'SELECT type, name, tbl_name, sql FROM sqlite_master',
    )) {
      return <Map<String, Object?>>[
        <String, Object?>{
          'type': 'view',
          'name': 'library_overview',
          'tbl_name': 'library_overview',
          'sql': 'CREATE VIEW library_overview AS SELECT 1 AS value',
        },
      ];
    }
    throw StateError('Unexpected SQL in view-only schema test: $sql');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

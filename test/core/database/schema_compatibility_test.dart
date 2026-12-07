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


    test('recognizes the preliminary SQLiteHelper V2 feature signature', () {
      expect(
        DatabaseSchemaCompatibility.classify({
          'listening_history': {
            'id', 'song_id', 'song_title', 'artist', 'duration_seconds',
            'timestamp',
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
            'is_identified',
          },
          'recognition_queue': {'id', 'fingerprint_id', 'attempts', 'status'},
          'enrichment_queue': {'id', 'song_id', 'fields_needed'},
          'wrapped_snapshots': {'id', 'year', 'data_json'},
          'smart_playlists': {'id', 'name', 'rule_type', 'params_json'},
          'dj_sessions': {'id', 'seed_track_id', 'queue_json'},
          'share_packages': {'id', 'package_path', 'content_json'},
          'lyrics_fts': {'song_id', 'content'},
        }),
        DatabaseSchemaProfile.sqliteHelperV2CoreSignature,
      );
    });

    test('recognizes the preliminary MediaIndex V1 signature', () {
      expect(
        DatabaseSchemaCompatibility.classify({
          'media_tracks': {
            'id', 'path', 'file_hash', 'indexed_at', 'last_modified',
            'file_extension', 'file_size_bytes',
          },
          'media_tracks_fts': {
            'id', 'title', 'artist', 'album', 'genre', 'composer',
          },
          'media_hashes': {'file_hash', 'track_id', 'path'},
          'duplicate_groups': {'id', 'reason', 'created_at'},
          'duplicate_group_tracks': {'group_id', 'track_id'},
        }),
        DatabaseSchemaProfile.mediaIndexV1CoreSignature,
      );
    });

    test('SQLiteHelper signature with a missing required history column stays unknown', () {
      expect(
        DatabaseSchemaCompatibility.classify({
          'listening_history': {
            'id', 'song_id', 'song_title', 'artist', 'duration_seconds',
          },
          'lyrics': {
            'id', 'song_id', 'content', 'format', 'is_synced', 'source',
            'created_at', 'is_user_edited',
          },
          'audio_fingerprints': {
            'id', 'song_id', 'file_hash', 'fingerprint_data', 'recorded_at',
            'is_identified',
          },
          'recognition_queue': <String>{},
          'enrichment_queue': <String>{},
          'wrapped_snapshots': <String>{},
          'smart_playlists': <String>{},
          'dj_sessions': <String>{},
          'share_packages': <String>{},
          'lyric_lines': <String>{},
          'lyrics_fts': <String>{},
        }),
        DatabaseSchemaProfile.unknown,
      );
    });

    test('MediaIndex signature with a missing required track column stays unknown', () {
      expect(
        DatabaseSchemaCompatibility.classify({
          'media_tracks': {
            'id', 'path', 'file_hash', 'indexed_at', 'last_modified',
            'file_extension',
          },
          'media_tracks_fts': <String>{},
          'media_hashes': {'file_hash', 'track_id', 'path'},
          'duplicate_groups': <String>{},
          'duplicate_group_tracks': <String>{},
        }),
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

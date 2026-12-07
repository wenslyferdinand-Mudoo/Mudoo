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

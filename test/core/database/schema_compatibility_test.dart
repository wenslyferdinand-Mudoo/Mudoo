import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/database/schema_compatibility.dart';

void main() {
  group('DatabaseSchemaCompatibility.classify', () {
    test('empty signature is empty', () {
      expect(
        DatabaseSchemaCompatibility.classify({}),
        DatabaseSchemaProfile.empty,
      );
    });

    test('recognizes canonical schema from required column signatures', () {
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
        }),
        DatabaseSchemaProfile.canonicalV2,
      );
    });

    test('recognizes legacy DAO schema', () {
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
        DatabaseSchemaProfile.legacyMigrationV1,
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
  });
}

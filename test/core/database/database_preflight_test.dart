import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/database/database_preflight.dart';
import 'package:mudoo/core/database/schema_compatibility.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  group('DatabasePreflight', () {
    test('missing file is reported without attempting to open SQLite', () async {
      var openAttempted = false;
      final preflight = DatabasePreflight(
        fileExists: (_) async => false,
        openReadOnly: (_) async {
          openAttempted = true;
          throw StateError('must not open a missing file');
        },
      );

      final result = await preflight.inspectExistingDatabase('/missing/mudoo.db');

      expect(result.status, DatabasePreflightStatus.missing);
      expect(result.schema, isNull);
      expect(result.userVersion, isNull);
      expect(result.requiresManualReview, isTrue);
      expect(openAttempted, isFalse);
    });

    test('filesystem inspection failure is reported as unreadable', () async {
      var openAttempted = false;
      final preflight = DatabasePreflight(
        fileExists: (_) async => throw StateError('filesystem unavailable'),
        openReadOnly: (_) async {
          openAttempted = true;
          throw StateError('must not reach SQLite');
        },
      );

      final result = await preflight.inspectExistingDatabase('/fixture/mudoo.db');

      expect(result.status, DatabasePreflightStatus.unreadable);
      expect(result.error, contains('filesystem unavailable'));
      expect(openAttempted, isFalse);
    });

    test('open failure is reported as unreadable, never treated as empty', () async {
      final preflight = DatabasePreflight(
        fileExists: (_) async => true,
        openReadOnly: (_) async => throw StateError('read-only open failed'),
      );

      final result = await preflight.inspectExistingDatabase('/fixture/mudoo.db');

      expect(result.status, DatabasePreflightStatus.unreadable);
      expect(result.error, contains('read-only open failed'));
      expect(result.requiresManualReview, isTrue);
    });

    test('successful inspection records schema and executes read-only SQL only',
        () async {
      final database = _RecordingDatabase();
      final preflight = DatabasePreflight(
        fileExists: (_) async => true,
        openReadOnly: (_) async => database,
      );

      final result = await preflight.inspectExistingDatabase('/fixture/mudoo.db');

      expect(result.status, DatabasePreflightStatus.inspected);
      expect(result.userVersion, 2);
      expect(result.schema?.profile,
          DatabaseSchemaProfile.canonicalCoreV2Signature);
      expect(result.schema?.tableColumns.keys,
          containsAll(<String>['tracks', 'playlists']));
      expect(result.schema?.foreignKeysByTable['tracks'], hasLength(1));
      expect(database.closed, isTrue);
      expect(database.statements, isNotEmpty);
      expect(
        database.statements.every(
          (sql) =>
              sql.startsWith('PRAGMA user_version') ||
              sql.startsWith('SELECT type, name, tbl_name, sql FROM sqlite_master') ||
              sql.startsWith('PRAGMA table_info(') ||
              sql.startsWith('PRAGMA foreign_key_list('),
        ),
        isTrue,
        reason: 'Preflight must not execute mutating SQL.',
      );
    });

    test('close failure invalidates an otherwise successful inspection',
        () async {
      final database = _RecordingDatabase(closeError: StateError('close failed'));
      final preflight = DatabasePreflight(
        fileExists: (_) async => true,
        openReadOnly: (_) async => database,
      );

      final result = await preflight.inspectExistingDatabase('/fixture/mudoo.db');

      expect(result.status, DatabasePreflightStatus.unreadable);
      expect(result.schema, isNotNull);
      expect(result.error, contains('Closing the read-only SQLite handle failed'));
      expect(result.error, contains('close failed'));
    });
  });
}

class _RecordingDatabase implements Database {
  _RecordingDatabase({this.closeError});

  final Object? closeError;
  final List<String> statements = <String>[];
  bool closed = false;

  static const _canonicalTracks = <String>[
    'id',
    'path',
    'title',
    'duration_ms',
    'file_hash',
    'date_added',
    'date_modified',
    'cover_art_path',
  ];

  static const _canonicalPlaylists = <String>[
    'id',
    'name',
    'type',
    'date_created',
    'date_modified',
  ];

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    statements.add(sql);

    if (sql == 'PRAGMA user_version') {
      return <Map<String, Object?>>[
        <String, Object?>{'user_version': 2},
      ];
    }

    if (sql.startsWith('SELECT type, name, tbl_name, sql FROM sqlite_master')) {
      return <Map<String, Object?>>[
        <String, Object?>{
          'type': 'table',
          'name': 'tracks',
          'tbl_name': 'tracks',
          'sql': 'CREATE TABLE tracks (...)',
        },
        <String, Object?>{
          'type': 'table',
          'name': 'playlists',
          'tbl_name': 'playlists',
          'sql': 'CREATE TABLE playlists (...)',
        },
        <String, Object?>{
          'type': 'index',
          'name': 'idx_tracks_path',
          'tbl_name': 'tracks',
          'sql': 'CREATE INDEX idx_tracks_path ON tracks(path)',
        },
      ];
    }

    if (sql.startsWith('PRAGMA table_info("tracks")')) {
      return _canonicalTracks
          .map((name) => <String, Object?>{'name': name})
          .toList(growable: false);
    }

    if (sql.startsWith('PRAGMA table_info("playlists")')) {
      return _canonicalPlaylists
          .map((name) => <String, Object?>{'name': name})
          .toList(growable: false);
    }

    if (sql.startsWith('PRAGMA foreign_key_list("tracks")')) {
      return <Map<String, Object?>>[
        <String, Object?>{
          'id': 0,
          'seq': 0,
          'table': 'albums',
          'from': 'album_id',
          'to': 'id',
          'on_update': 'NO ACTION',
          'on_delete': 'SET NULL',
          'match': 'NONE',
        },
      ];
    }

    if (sql.startsWith('PRAGMA foreign_key_list(')) {
      return <Map<String, Object?>>[];
    }

    throw StateError('Unexpected SQL in preflight test: $sql');
  }

  @override
  Future<void> close() async {
    closed = true;
    if (closeError != null) throw closeError!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

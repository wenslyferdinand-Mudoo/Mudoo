// Integration tests for DatabasePreflight using a real SQLite engine
// (sqflite_common_ffi) and isolated temporary database files.
//
// IMPORTANT LIMITATION: these tests validate the sqflite_common_ffi engine on
// the host VM. They do NOT validate Android's sqflite plugin behavior
// (different native SQLite builds, WAL defaults, file locking). Android
// validation on real devices/emulators is still required before any runtime
// wiring.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/database/database_preflight.dart';
import 'package:mudoo/core/database/schema_compatibility.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('mudoo_preflight_ffi_');
  });

  tearDownAll(() async {
    // The FFI isolate may still hold file handles briefly; never fail the
    // suite on temp-dir cleanup. Leftovers live in the OS temp directory.
    try {
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    } on FileSystemException {
      // ignore: avoid_print
      print('tearDownAll: temp dir cleanup skipped (file lock)');
    }
  });

  String dbPath(String name) => '${tempDir.path}${Platform.pathSeparator}$name';

  /// Opens a real SQLite file through the FFI factory.
  Future<Database> openFfi(String path) => databaseFactoryFfi.openDatabase(
    path,
    options: OpenDatabaseOptions(singleInstance: false),
  );

  /// Preflight wired to the real FFI engine, read-only, no callbacks.
  DatabasePreflight ffiPreflight() => DatabasePreflight(
    openReadOnly: (path) => databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        readOnly: true,
        singleInstance: false,
      ),
    ),
  );

  Future<List<int>> fileBytes(String path) => File(path).readAsBytes();

  Future<int> userVersion(String path) async {
    final db = await openFfi(path);
    try {
      final rows = await db.rawQuery('PRAGMA user_version');
      return rows.first.values.first as int;
    } finally {
      await db.close();
    }
  }

  group('DatabasePreflight + real SQLite (sqflite_common_ffi)', () {
    test('missing file returns missing and creates nothing', () async {
      final path = dbPath('absent.db');
      final result = await ffiPreflight().inspectExistingDatabase(path);
      expect(result.status, DatabasePreflightStatus.missing);
      expect(await File(path).exists(), isFalse);
    });

    test('empty database is classified empty, not canonical', () async {
      final path = dbPath('empty.db');
      final db = await openFfi(path);
      await db.execute('PRAGMA user_version = 0');
      await db.close();

      final before = await fileBytes(path);
      final result = await ffiPreflight().inspectExistingDatabase(path);

      expect(result.status, DatabasePreflightStatus.inspected);
      expect(result.schema!.profile, DatabaseSchemaProfile.empty);
      expect(result.userVersion, 0);
      expect(await fileBytes(path), before);
    });

    test('canonical V2 signature is recognized', () async {
      final path = dbPath('canonical.db');
      final db = await openFfi(path);
      await db.execute('PRAGMA user_version = 2');
      await db.execute('''
        CREATE TABLE tracks (
          id TEXT PRIMARY KEY, path TEXT, title TEXT, duration_ms INTEGER,
          file_hash TEXT, date_added INTEGER, date_modified INTEGER,
          cover_art_path TEXT
        )
      ''');
      await db.execute('''
        CREATE TABLE playlists (
          id TEXT PRIMARY KEY, name TEXT, type TEXT,
          date_created INTEGER, date_modified INTEGER
        )
      ''');
      await db.execute('CREATE INDEX idx_t ON tracks(title)');
      await db.close();

      final result = await ffiPreflight().inspectExistingDatabase(path);
      expect(result.status, DatabasePreflightStatus.inspected);
      expect(result.schema!.profile, DatabaseSchemaProfile.canonicalCoreV2Signature);
      expect(result.userVersion, 2);
      expect(result.schema!.tableColumns['tracks'], isNotNull);
    });

    test('legacy DAO MigrationV1 signature is recognized', () async {
      final path = dbPath('legacy.db');
      final db = await openFfi(path);
      await db.execute('PRAGMA user_version = 1');
      await db.execute('''
        CREATE TABLE tracks (
          id TEXT PRIMARY KEY, path TEXT, title TEXT, duration_ms INTEGER,
          album_art_path TEXT
        )
      ''');
      await db.execute('''
        CREATE TABLE playlists (
          id TEXT PRIMARY KEY, name TEXT, cover_url TEXT,
          is_system INTEGER, created_at INTEGER, updated_at INTEGER
        )
      ''');
      await db.close();

      final result = await ffiPreflight().inspectExistingDatabase(path);
      expect(result.status, DatabasePreflightStatus.inspected);
      expect(result.schema!.profile, DatabaseSchemaProfile.legacyDaoV1CoreSignature);
    });

    test('partial signature is classified unknown', () async {
      final path = dbPath('partial.db');
      final db = await openFfi(path);
      await db.execute('''
        CREATE TABLE tracks (id TEXT PRIMARY KEY, path TEXT, title TEXT)
      ''');
      await db.close();

      final result = await ffiPreflight().inspectExistingDatabase(path);
      expect(result.schema!.profile, DatabaseSchemaProfile.unknown);
    });

    test('view-only database is classified empty/unknown, never canonical',
        () async {
      final path = dbPath('viewonly.db');
      final db = await openFfi(path);
      await db.execute('CREATE TABLE base (id INTEGER PRIMARY KEY, v TEXT)');
      await db.execute('CREATE VIEW v_only AS SELECT id, v FROM base');
      await db.execute('DROP TABLE base');
      await db.close();

      final result = await ffiPreflight().inspectExistingDatabase(path);
      expect(result.status, DatabasePreflightStatus.inspected);
      // View-only schemas must not be reported as empty/fresh install.
      expect(result.schema!.profile, DatabaseSchemaProfile.unknown);
    });

    test('indexes and triggers do not change classification inputs', () async {
      final path = dbPath('objects.db');
      final db = await openFfi(path);
      await db.execute('''
        CREATE TABLE tracks (
          id TEXT PRIMARY KEY, path TEXT, title TEXT, duration_ms INTEGER,
          file_hash TEXT, date_added INTEGER, date_modified INTEGER,
          cover_art_path TEXT
        )
      ''');
      await db.execute('''
        CREATE TABLE playlists (
          id TEXT PRIMARY KEY, name TEXT, type TEXT,
          date_created INTEGER, date_modified INTEGER
        )
      ''');
      await db.execute('CREATE INDEX idx_a ON tracks(title)');
      await db.execute('CREATE UNIQUE INDEX idx_b ON playlists(name)');
      await db.execute('''
        CREATE TRIGGER trg AFTER INSERT ON tracks BEGIN
          SELECT 1;
        END
      ''');
      await db.close();

      final result = await ffiPreflight().inspectExistingDatabase(path);
      expect(result.schema!.profile, DatabaseSchemaProfile.canonicalCoreV2Signature);
    });

    test('FTS5 virtual tables are excluded from sqlite_% filter check',
        () async {
      final path = dbPath('fts.db');
      final db = await openFfi(path);
      await db.execute('''
        CREATE TABLE tracks (
          id TEXT PRIMARY KEY, path TEXT, title TEXT, duration_ms INTEGER,
          file_hash TEXT, date_added INTEGER, date_modified INTEGER,
          cover_art_path TEXT
        )
      ''');
      await db.execute('''
        CREATE TABLE playlists (
          id TEXT PRIMARY KEY, name TEXT, type TEXT,
          date_created INTEGER, date_modified INTEGER
        )
      ''');
      await db.execute('''
        CREATE VIRTUAL TABLE tracks_fts USING fts5(title, content='tracks')
      ''');
      await db.close();

      final result = await ffiPreflight().inspectExistingDatabase(path);
      expect(result.status, DatabasePreflightStatus.inspected);
      expect(result.schema!.profile, DatabaseSchemaProfile.canonicalCoreV2Signature);
    });

    test('foreign keys are inspected without modification', () async {
      final path = dbPath('fk.db');
      final db = await openFfi(path);
      await db.execute('PRAGMA foreign_keys = ON');
      await db.execute('''
        CREATE TABLE tracks (
          id TEXT PRIMARY KEY, path TEXT, title TEXT, duration_ms INTEGER,
          file_hash TEXT, date_added INTEGER, date_modified INTEGER,
          cover_art_path TEXT
        )
      ''');
      await db.execute('''
        CREATE TABLE playlists (
          id TEXT PRIMARY KEY, name TEXT, type TEXT,
          date_created INTEGER, date_modified INTEGER
        )
      ''');
      await db.execute('''
        CREATE TABLE playlist_tracks (
          playlist_id TEXT NOT NULL,
          track_id TEXT NOT NULL,
          position INTEGER NOT NULL,
          PRIMARY KEY (playlist_id, track_id),
          FOREIGN KEY (playlist_id) REFERENCES playlists(id) ON DELETE CASCADE,
          FOREIGN KEY (track_id) REFERENCES tracks(id) ON DELETE CASCADE
        )
      ''');
      await db.execute('''
        INSERT INTO tracks (id, path, title, duration_ms, file_hash,
          date_added, date_modified)
        VALUES ('t1', '/a.mp3', 'Song', 1000, 'h1', 1, 1)
      ''');
      await db.execute('''
        INSERT INTO playlists (id, name, type, date_created, date_modified)
        VALUES ('p1', 'Mix', 'manual', 1, 1)
      ''');
      await db.execute('''
        INSERT INTO playlist_tracks (playlist_id, track_id, position)
        VALUES ('p1', 't1', 0)
      ''');
      await db.close();

      final before = await fileBytes(path);
      final result = await ffiPreflight().inspectExistingDatabase(path);

      expect(result.status, DatabasePreflightStatus.inspected);
      expect(result.schema!.profile, DatabaseSchemaProfile.canonicalCoreV2Signature);
      expect(result.schema!.tableColumns.containsKey('playlist_tracks'), isTrue);
      expect(await fileBytes(path), before);
    });

    test('unexpected user_version is reported, not treated as empty',
        () async {
      final path = dbPath('version9.db');
      final db = await openFfi(path);
      await db.execute('PRAGMA user_version = 9');
      await db.execute('CREATE TABLE unrelated (id INTEGER PRIMARY KEY)');
      await db.close();

      final result = await ffiPreflight().inspectExistingDatabase(path);
      expect(result.status, DatabasePreflightStatus.inspected);
      expect(result.userVersion, 9);
      expect(result.schema!.profile, DatabaseSchemaProfile.unknown);
    });

    test('corrupted file returns unreadable and never empty', () async {
      final path = dbPath('corrupt.db');
      await File(path).writeAsBytes(List.filled(4096, 0xAB));

      final result = await ffiPreflight().inspectExistingDatabase(path);
      expect(result.status, DatabasePreflightStatus.unreadable);
      expect(result.error, isNotNull);
      expect(result.error, isNotEmpty);
      // Critical: a corrupt file must never be reported as empty/inspected.
      expect(result.status, isNot(DatabasePreflightStatus.inspected));
    });

    test('preflight performs no writes: user_version and bytes unchanged',
        () async {
      final path = dbPath('nowrite.db');
      final db = await openFfi(path);
      await db.execute('PRAGMA user_version = 7');
      await db.execute('''
        CREATE TABLE tracks (
          id TEXT PRIMARY KEY, path TEXT, title TEXT, duration_ms INTEGER,
          file_hash TEXT, date_added INTEGER, date_modified INTEGER,
          cover_art_path TEXT
        )
      ''');
      await db.execute('''
        CREATE TABLE playlists (
          id TEXT PRIMARY KEY, name TEXT, type TEXT,
          date_created INTEGER, date_modified INTEGER
        )
      ''');
      await db.execute(
        '''
INSERT INTO tracks (id, path, title, duration_ms, file_hash,
  date_added, date_modified) VALUES ('x','/x','X',1,'h',1,1)
''',
      );
      await db.close();

      final beforeBytes = await fileBytes(path);
      final beforeVersion = await userVersion(path);
      final beforeTracks = await _countRows(path, 'tracks');

      final result = await ffiPreflight().inspectExistingDatabase(path);

      expect(result.status, DatabasePreflightStatus.inspected);
      expect(await userVersion(path), beforeVersion);
      expect(await _countRows(path, 'tracks'), beforeTracks);
      expect(await fileBytes(path), beforeBytes);
    });
  });

  group('DatabasePreflight safety properties', () {
    test('never creates a missing database file', () async {
      final path = dbPath('never_created.db');
      await ffiPreflight().inspectExistingDatabase(path);
      expect(await File(path).exists(), isFalse);
      // wal/shm sidecars must not appear either
      expect(await File('$path-wal').exists(), isFalse);
      expect(await File('$path-shm').exists(), isFalse);
    });

    test('requiresManualReview is always true', () async {
      final path = dbPath('review.db');
      final db = await openFfi(path);
      await db.execute('CREATE TABLE t (id INTEGER)');
      await db.close();

      final result = await ffiPreflight().inspectExistingDatabase(path);
      expect(result.requiresManualReview, isTrue);
    });
  });
}

Future<int> _countRows(String path, String table) async {
  final db = await databaseFactoryFfi.openDatabase(
    path,
    options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
  );
  try {
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM "$table"');
    return rows.first['c'] as int;
  } finally {
    await db.close();
  }
}

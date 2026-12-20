import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/database/database_schema.dart';
import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/core/services/media_scanner_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Real scan against the real schema: indexing still works with fingerprinting
/// disabled, file_hash duplicate detection is intact, tracks.fingerprint and
/// tracks.is_identified keep their defaults.
void main() {
  late Database db;
  late Directory music;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: MEDIA_LIBRARY_DB_VERSION,
        onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
        onCreate: (d, v) async {
          for (final s in ALL_CREATE_TABLES) {
            await d.execute(s);
          }
        },
      ),
    );
    MudooDatabase.instance.setDatabaseForTesting(db);
    music = await Directory.systemTemp.createTemp('scan_fp');
  });

  tearDown(() async {
    await MudooDatabase.instance.close();
    if (music.existsSync()) await music.delete(recursive: true);
  });

  test('scan indexes files, keeps MD5 file_hash and duplicate detection, '
      'and leaves fingerprint columns at their defaults', () async {
    final a = List<int>.generate(5000, (i) => i & 0xff);
    final b = List<int>.generate(7000, (i) => (i * 3) & 0xff);
    File('${music.path}/Artist - One.mp3').writeAsBytesSync(a);
    File('${music.path}/Artist - One (copy).mp3').writeAsBytesSync(a);
    File('${music.path}/Artist - Two.mp3').writeAsBytesSync(b);

    final result = await MediaScannerService().scanDirectory(music.path);

    expect(result.errorMessages, isEmpty);
    expect(result.totalFilesFound, 3);
    expect(result.newTracksAdded, 3);

    final rows = await db.query('tracks');
    expect(rows, hasLength(3));
    for (final r in rows) {
      expect(r['fingerprint'], isNull);
      expect(r['is_identified'], 0);
    }
    final hashes = rows.map((r) => r['file_hash']).toSet();
    expect(hashes, {md5.convert(a).toString(), md5.convert(b).toString()});

    final dupes = await MudooDatabase.instance.getDuplicateTracks();
    expect(dupes, hasLength(2));
    expect(dupes.map((r) => r['file_hash']).toSet(), {md5.convert(a).toString()});
  });
}

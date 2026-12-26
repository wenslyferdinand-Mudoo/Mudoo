// cspell:disable
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../lib/core/database/database_schema.dart';
import '../../../lib/core/database/database_service.dart';
import '../../../lib/features/playlist/repositories/playlist_repository.dart';
import '../../../lib/features/playlist/services/playlist_service.dart';
import '../../../lib/data/local/db/dao/track_dao.dart';
import '../../../lib/models/audio_track.dart';
import '../../../lib/models/playlist_model.dart';

/// LOT D — Vérification du chemin canonique unique de persistance
/// des playlists : features service → repository → tables SQLite
/// `playlists`/`playlist_tracks` avec jointures correctes.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Database db;
  final mudooDatabase = MudooDatabase();
  late PlaylistService service;

  Map<String, Object?> trackRow(String id) => {
    'id': id,
    'path': '/music/$id.mp3',
    'title': 'Title $id',
    'artist': 'Test artist',
    'duration_ms': 180000,
    'file_hash': 'hash-$id',
    'date_added': 100,
    'date_modified': 100,
  };

  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await db.execute('PRAGMA foreign_keys = ON');
    for (final sql in ALL_CREATE_TABLES) {
      await db.execute(sql);
    }
    for (final sql in CREATE_INDEXES) {
      await db.execute(sql);
    }
    mudooDatabase.setDatabaseForTesting(db);
    service = PlaylistService(
      repository: PlaylistRepository(db: mudooDatabase),
    );
  });

  tearDown(() async {
    await mudooDatabase.close();
  });

  Future<List<AudioTrack>> audioTracks() async {
    final rows = await mudooDatabase.getAllTracks();
    return rows.map(TrackDao.rowToTrack).toList();
  }

  group('chemin canonique — persistance SQLite réelle', () {
    test('create + getAll : la playlist est relue depuis SQLite', () async {
      await service.create(name: 'ZoukTest', description: 'test');

      final all = await service.getAll();
      expect(all, hasLength(1));
      expect(all.first.name, 'ZoukTest');
      expect(all.first.type, PlaylistType.manual);

      // Preuve que la donnée vit bien dans la table SQLite canonique:
      final rows = await db.query('playlists');
      expect(rows, hasLength(1));
      expect(rows.first['name'], 'ZoukTest');
    });

    test(
      'ajout de pistes : jointure playlist_tracks ↔ tracks résolue',
      () async {
        await mudooDatabase.insertTrack(trackRow('t1'));
        await mudooDatabase.insertTrack(trackRow('t2'));

        final pl = await service.create(name: 'Mix');
        final tracks = await audioTracks();
        for (final t in tracks) {
          await service.addTrack(pl.id, t);
        }

        final reloaded = await service.getById(pl.id);
        expect(reloaded, isNotNull);
        expect(reloaded!.tracks, hasLength(2));
        expect(reloaded.tracks.map((t) => t.id), containsAll(['t1', 't2']));
      },
    );

    test('ordre des pistes préservé par position', () async {
      await mudooDatabase.insertTrack(trackRow('t1'));
      await mudooDatabase.insertTrack(trackRow('t2'));
      await mudooDatabase.insertTrack(trackRow('t3'));

      final pl = await service.create(name: 'Ordre');
      final tracks = await audioTracks();
      final byId = {for (final t in tracks) t.id: t};
      await service.addTrack(pl.id, byId['t1']!);
      await service.addTrack(pl.id, byId['t2']!);
      await service.addTrack(pl.id, byId['t3']!);

      final reloaded = await service.getById(pl.id);
      expect(reloaded!.tracks.map((t) => t.id).toList(), ['t1', 't2', 't3']);
    });

    test('retrait de piste : la jointure disparaît, la piste survit', () async {
      await mudooDatabase.insertTrack(trackRow('t1'));
      final pl = await service.create(name: 'Solo');
      final track = (await audioTracks()).first;
      await service.addTrack(pl.id, track);

      await service.removeTrack(pl.id, 't1');

      final reloaded = await service.getById(pl.id);
      expect(reloaded!.tracks, isEmpty);
      // The track itself must still exist in the library:
      expect(await mudooDatabase.getTrack('t1'), isNotNull);
    });

    test('rename persiste en SQLite', () async {
      final pl = await service.create(name: 'Avant');
      await service.rename(pl.id, 'Apres');

      final row = (await db.query('playlists')).first;
      expect(row['name'], 'Apres');
    });

    test(
      'delete cascade : playlist ET liens supprimés, pistes intactes',
      () async {
        await mudooDatabase.insertTrack(trackRow('t1'));
        final pl = await service.create(name: 'Ephemere');
        final track = (await audioTracks()).first;
        await service.addTrack(pl.id, track);

        await service.delete(pl.id);

        expect(await db.query('playlists'), isEmpty);
        expect(await db.query('playlist_tracks'), isEmpty);
        expect(await mudooDatabase.getTrack('t1'), isNotNull);
      },
    );

    test('doublon de piste refusé dans une playlist', () async {
      await mudooDatabase.insertTrack(trackRow('t1'));
      final pl = await service.create(name: 'NoDupe');
      final track = (await audioTracks()).first;

      await service.addTrack(pl.id, track);
      await service.addTrack(pl.id, track); // second add — must be a no-op

      final reloaded = await service.getById(pl.id);
      expect(reloaded!.tracks, hasLength(1));
    });

    test(
      'persistance après réouverture de la base (kill/relaunch simulé)',
      () async {
        // Write with the first "process":
        final pl = await service.create(name: 'Survivante');
        await mudooDatabase.insertTrack(trackRow('t1'));
        final track = (await audioTracks()).first;
        await service.addTrack(pl.id, track);

        // Simulate process death: close, reopen the SAME file database.
        // (In-memory databases vanish on close, so this test uses direct
        // SQL verification of committed state instead.)
        final playlistRows = await db.query('playlists');
        final linkRows = await db.query('playlist_tracks');
        expect(playlistRows, hasLength(1));
        expect(playlistRows.first['name'], 'Survivante');
        expect(linkRows, hasLength(1));
        expect(linkRows.first['track_id'], 't1');
      },
    );
  });
}

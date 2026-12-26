// cspell:disable
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../lib/core/database/database_schema.dart';
import '../../../lib/core/database/database_service.dart';

/// P0 — Vérification de la sémantique d'enregistrement des écoutes :
///  - recordPlayStart = compteur de démarrages confirmés (atomique)
///  - recordListeningSession = durée réellement écoutée (intégrité FK)
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Database db;
  final mudooDatabase = MudooDatabase();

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
  });

  tearDown(() async {
    await mudooDatabase.close();
  });

  Map<String, Object?> trackRow({required String id}) => {
    'id': id,
    'path': '/music/$id.mp3',
    'title': 'Title $id',
    'artist': 'Test artist',
    'duration_ms': 200000,
    'file_hash': 'hash-$id',
    'date_added': 100,
    'date_modified': 100,
  };

  group('recordPlayStart — compteur de démarrages confirmés', () {
    test('incrémente play_count exactement une fois par appel', () async {
      await mudooDatabase.insertTrack(trackRow(id: 't1'));

      await mudooDatabase.recordPlayStart(trackId: 't1');
      await mudooDatabase.recordPlayStart(trackId: 't1');

      final row = await mudooDatabase.getTrack('t1');
      expect(row?['play_count'], 2);
    });

    test('renseigne last_played au moment du démarrage', () async {
      await mudooDatabase.insertTrack(trackRow(id: 't1'));
      await mudooDatabase.recordPlayStart(trackId: 't1', playedAtMs: 42000);

      final row = await mudooDatabase.getTrack('t1');
      expect(row?['last_played'], 42000);
    });

    test('piste absente → aucune ligne modifiée, aucune exception', () async {
      await mudooDatabase.recordPlayStart(trackId: 'inconnu');
      final count = await mudooDatabase.getTrackCount();
      expect(count, 0);
    });

    test(
      'n’écrit AUCUNE ligne listening_history (rôle réservé aux sessions)',
      () async {
        await mudooDatabase.insertTrack(trackRow(id: 't1'));
        await mudooDatabase.recordPlayStart(trackId: 't1');

        final rows = await db.query('listening_history');
        expect(rows, isEmpty);
      },
    );
  });

  group('recordListeningSession — durée réellement écoutée', () {
    test('insère la durée mesurée, pas la durée du fichier', () async {
      await mudooDatabase.insertTrack(trackRow(id: 't1'));

      final inserted = await mudooDatabase.recordListeningSession(
        trackId: 't1',
        durationListenedMs: 4700,
        completionPercentage: 2.35,
        playedAtMs: 99000,
      );

      expect(inserted, isTrue);
      final rows = await db.query('listening_history');
      expect(rows, hasLength(1));
      expect(rows.first['track_id'], 't1');
      expect(rows.first['duration_listened_ms'], 4700);
      expect(rows.first['completion_percentage'], closeTo(2.35, 0.001));
      expect(rows.first['played_at'], 99000);
    });

    test(
      'piste absente de tracks → insertion refusée proprement (FK intacte)',
      () async {
        final inserted = await mudooDatabase.recordListeningSession(
          trackId: 'fantome',
          durationListenedMs: 1000,
        );

        expect(inserted, isFalse);
        final rows = await db.query('listening_history');
        expect(rows, isEmpty);
      },
    );

    test(
      'n’incrémente PAS play_count (rôle réservé au démarrage confirmé)',
      () async {
        await mudooDatabase.insertTrack(trackRow(id: 't1'));
        await mudooDatabase.recordListeningSession(
          trackId: 't1',
          durationListenedMs: 3000,
        );

        final row = await mudooDatabase.getTrack('t1');
        expect(row?['play_count'], 0);
      },
    );
  });

  group('séparation des rôles — scénario complet', () {
    test(
      'démarrage confirmé puis fin de session → données cohérentes',
      () async {
        await mudooDatabase.insertTrack(trackRow(id: 't1'));

        // 1. Playback confirmed → counter.
        await mudooDatabase.recordPlayStart(trackId: 't1', playedAtMs: 1000);
        // 2. Session ends after 30s actually listened.
        await mudooDatabase.recordListeningSession(
          trackId: 't1',
          durationListenedMs: 30000,
          completionPercentage: 15.0,
          playedAtMs: 1000,
        );

        final track = await mudooDatabase.getTrack('t1');
        expect(track?['play_count'], 1);

        final history = await db.query('listening_history');
        expect(history, hasLength(1));
        expect(history.first['duration_listened_ms'], 30000);
      },
    );

    test('échec de lecture simulé : ni compteur ni historique', () async {
      await mudooDatabase.insertTrack(trackRow(id: 't1'));
      // No recordPlayStart call — the load failed before confirmation.
      final track = await mudooDatabase.getTrack('t1');
      expect(track?['play_count'], 0);
      expect(await db.query('listening_history'), isEmpty);
    });
  });
}

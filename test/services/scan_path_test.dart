// cspell:disable
import 'package:flutter_test/flutter_test.dart';

import '../../lib/models/audio_track.dart';
import '../../lib/services/media_library_service.dart';
import '../../lib/services/music_scanner_service.dart';

void main() {
  AudioTrack track(String id, String path, {String title = 'T'}) =>
      AudioTrack(id: id, path: path, title: title, durationMs: 1000);

  group('physicalScanPath — chemin physique persisté', () {
    test('résout les alias Android en préservant la casse', () {
      expect(
        MusicScannerService.physicalScanPath('/sdcard/Music/Title_Case.MP3'),
        '/storage/emulated/0/Music/Title_Case.MP3',
      );
      expect(
        MusicScannerService.physicalScanPath('/mnt/sdcard/Music/A.mp3'),
        '/storage/emulated/0/Music/A.mp3',
      );
      expect(
        MusicScannerService.physicalScanPath(
          '/storage/self/primary/Music/B.mp3',
        ),
        '/storage/emulated/0/Music/B.mp3',
      );
    });

    test('ne modifie JAMAIS la casse d\'origine', () {
      const mixed = '/storage/emulated/0/Music/24H_POUR_CHANGER_TA_VIE.MP3';
      expect(MusicScannerService.physicalScanPath(mixed), mixed);
      const lower = '/storage/emulated/0/music/24h_pour_changer_ta_vie.mp3';
      expect(MusicScannerService.physicalScanPath(lower), lower);
    });

    test('la racine alias seule est résolue', () {
      expect(
        MusicScannerService.physicalScanPath('/sdcard'),
        '/storage/emulated/0',
      );
    });

    test('chemins non-Android inchangés', () {
      expect(
        MusicScannerService.physicalScanPath('C:\\Music\\a.mp3'),
        'C:/Music/a.mp3',
      );
    });
  });

  group('canonicalScanPath — comparaison uniquement', () {
    test('ignore la casse et les alias pour la comparaison', () {
      expect(
        MusicScannerService.canonicalScanPath('/sdcard/Music/A.MP3'),
        MusicScannerService.canonicalScanPath(
          '/storage/emulated/0/music/a.mp3',
        ),
      );
    });
  });

  group('canonicalizeTracks — stockage physique', () {
    test('alias résolu, casse d\'origine conservée dans le chemin', () {
      final result = MediaLibraryService.canonicalizeTracks([
        track('id1', '/sdcard/Music/Title_Case.MP3'),
      ]);
      expect(result, hasLength(1));
      expect(result.first.path, '/storage/emulated/0/Music/Title_Case.MP3');
      expect(
        result.first.id,
        AudioTrack.generateId('/storage/emulated/0/Music/Title_Case.MP3'),
      );
    });

    test('chemin déjà physique inchangé', () {
      const p = '/storage/emulated/0/Music/MixedCase.MP3';
      final result = MediaLibraryService.canonicalizeTracks([track('id2', p)]);
      expect(result.first.path, p);
      expect(result.first.id, 'id2');
    });

    test('deux variantes de casse du même fichier → un seul gagnant', () {
      final result = MediaLibraryService.canonicalizeTracks([
        track('low', '/storage/emulated/0/music/a.mp3'),
        track('mix', '/storage/emulated/0/Music/A.MP3'),
      ]);
      expect(result, hasLength(1));
      // Le premier gagne : son chemin physique est conservé tel quel.
      expect(result.first.path, '/storage/emulated/0/music/a.mp3');
    });

    test('alias + casse dupliqués → déduplication par comparaison', () {
      final result = MediaLibraryService.canonicalizeTracks([
        track('a', '/sdcard/Music/Song.MP3'),
        track('b', '/storage/emulated/0/music/song.mp3'),
      ]);
      expect(result, hasLength(1));
      expect(result.first.path, '/storage/emulated/0/Music/Song.MP3');
    });

    test('chemins distincts tous conservés', () {
      final result = MediaLibraryService.canonicalizeTracks([
        track('a', '/storage/emulated/0/Music/A.mp3'),
        track('b', '/storage/emulated/0/Music/B.mp3'),
      ]);
      expect(result, hasLength(2));
    });
  });
}

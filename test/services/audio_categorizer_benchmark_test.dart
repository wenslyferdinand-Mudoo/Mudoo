
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/features/media_library/services/audio_categorizer.dart';

void main() {
  test('Benchmark AudioCategorizer.detectLanguage', () {
    // Test case 1: False positive avoidance
    final trackSoul = AudioTrack(
      id: 'soul',
      path: 'soul.mp3',
      title: 'Soul Music',
      artist: 'Soul Artist',
      durationMs: 180000,
    );
    // 'ou' is in _creoleWords. 'soul' contains 'ou'.
    // Old version would return langCreoleHaitian.
    // New version should return langUnknown or langEnglish (if music/artist match).
    final langSoul = AudioCategorizer.detectLanguage(trackSoul);
    print('Language for Soul: $langSoul');

    final tracks = List.generate(20000, (i) {
      String title;
      if (i % 4 == 0) title = 'Bèl lanmou $i'; // Creole match
      else if (i % 4 == 1) title = 'Amour éternel $i'; // French match
      else if (i % 4 == 2) title = 'Forever love $i'; // English match
      else title = 'Generic track $i'; // No match

      return AudioTrack(
        id: '$i',
        path: '/path/to/song_$i.mp3',
        title: title,
        artist: 'Artist $i',
        genre: 'Pop',
        durationMs: 180000,
      );
    });

    final stopwatch = Stopwatch()..start();
    for (final track in tracks) {
      AudioCategorizer.detectLanguage(track);
    }
    stopwatch.stop();

    print('⚡ Benchmark: 20000 tracks processed in ${stopwatch.elapsedMilliseconds}ms');
  });
}

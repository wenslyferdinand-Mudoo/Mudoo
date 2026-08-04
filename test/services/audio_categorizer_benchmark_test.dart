import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/features/media_library/services/audio_categorizer.dart';

void main() {
  group('AudioCategorizer Performance Benchmark', () {
    test('Benchmark normalizeLanguage and detectStyle', () {
      final track = AudioTrack(
        id: 'bench-1',
        path: '/path/to/my_favorite_gospel_soul_song.mp3',
        title: 'Ciel et Terre Gospel',
        artist: 'The Joyful Soul Singers',
        genre: 'Religious Gospel',
        durationMs: 240000,
      );

      const iterations = 100000;

      // Measure normalizeLanguage
      final stopwatchLang = Stopwatch()..start();
      for (var i = 0; i < iterations; i++) {
        AudioCategorizer.normalizeLanguage('french');
        AudioCategorizer.normalizeLanguage('ht');
        AudioCategorizer.normalizeLanguage('spanish');
        AudioCategorizer.normalizeLanguage('eng');
        AudioCategorizer.normalizeLanguage('unknown_lang');
      }
      stopwatchLang.stop();

      // Measure detectStyle
      final stopwatchStyle = Stopwatch()..start();
      for (var i = 0; i < iterations; i++) {
        AudioCategorizer.detectStyle(track);
      }
      stopwatchStyle.stop();

      print('⚡ [Benchmark] normalizeLanguage x${iterations * 5}: ${stopwatchLang.elapsedMilliseconds}ms');
      print('⚡ [Benchmark] detectStyle x$iterations: ${stopwatchStyle.elapsedMilliseconds}ms');

      expect(AudioCategorizer.normalizeLanguage('french'), equals('Français'));
      expect(AudioCategorizer.detectStyle(track), equals('Gospel/Spirituel'));
    });
  });
}

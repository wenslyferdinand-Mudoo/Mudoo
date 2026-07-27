import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/features/media_library/services/audio_categorizer.dart';

void main() {
  test('Benchmark AudioCategorizer performance', () {
    final tracks = List.generate(10000, (i) {
      return AudioTrack(
        id: 'track_$i',
        path: '/music/track_$i.mp3',
        title: 'Just a normal title with some words $i',
        artist: 'Just a normal artist with some words $i',
        genre: 'A normal genre $i',
        durationMs: 180000,
      );
    });

    // Warm-up
    for (int i = 0; i < 2000; i++) {
      AudioCategorizer.detectLanguage(tracks[i]);
      AudioCategorizer.detectStyle(tracks[i]);
    }

    final stopwatch = Stopwatch()..start();
    const iterations = 15;
    for (int run = 0; run < iterations; run++) {
      for (final track in tracks) {
        AudioCategorizer.detectLanguage(track);
        AudioCategorizer.detectStyle(track);
      }
    }
    stopwatch.stop();
    print('BENCHMARK: Time taken to process ${10000 * iterations} tracks: ${stopwatch.elapsedMilliseconds} ms');
    expect(stopwatch.elapsedMilliseconds, isPositive);
  });
}

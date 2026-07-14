
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/features/media_library/services/audio_categorizer.dart';

void main() {
  test('Benchmark AudioCategorizer.detectLanguage', () {
    const int trackCount = 5000;
    final tracks = List.generate(trackCount, (i) {
      return AudioTrack(
        id: 'track_$i',
        path: '/storage/emulated/0/Music/track_$i.mp3',
        title: i % 4 == 0 ? 'Lanmou pou Ayiti' :
               i % 4 == 1 ? 'L\'amour est bleu' :
               i % 4 == 2 ? 'Love is all around' : 'Amor de mis amores',
        artist: i % 3 == 0 ? 'Mickael Guirand' :
                i % 3 == 1 ? 'Charles Aznavour' : 'The Beatles',
        genre: i % 5 == 0 ? 'Compas' : 'Pop',
        durationMs: 180000,
      );
    });

    final stopwatch = Stopwatch()..start();

    for (final track in tracks) {
      AudioCategorizer.detectLanguage(track);
    }

    stopwatch.stop();
    print('BENCHMARK: Time to detect language for $trackCount tracks: ${stopwatch.elapsedMilliseconds}ms');
  });
}

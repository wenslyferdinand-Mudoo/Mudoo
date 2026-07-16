
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/features/media_library/services/audio_categorizer.dart';

void main() {
  test('Benchmark AudioCategorizer performance', () {
    final tracksMatch = List.generate(500, (i) => AudioTrack(
      id: 'track_match_$i',
      path: '/path/to/song_$i.mp3',
      title: 'Title with lanmou at the end $i',
      artist: 'Artist name $i',
      genre: 'Pop',
      durationMs: 180000,
    ));

    final tracksNoMatch = List.generate(500, (i) => AudioTrack(
      id: 'track_nomatch_$i',
      path: '/path/to/song_$i.mp3',
      title: 'Just some random words that do not match anything $i',
      artist: 'Unknown Artist $i',
      genre: 'Pop',
      durationMs: 180000,
    ));

    final allTracks = [...tracksMatch, ...tracksNoMatch];

    // Warm up
    for (int i = 0; i < 1000; i++) {
      AudioCategorizer.detectLanguage(allTracks[i % 1000]);
    }

    const iterations = 10;
    final results = <int>[];

    for (int j = 0; j < iterations; j++) {
      final stopwatch = Stopwatch()..start();
      for (final track in allTracks) {
        AudioCategorizer.detectLanguage(track);
        AudioCategorizer.detectStyle(track);
      }
      stopwatch.stop();
      results.add(stopwatch.elapsedMicroseconds);
    }

    final averageTime = results.reduce((a, b) => a + b) / iterations;
    print('Processed 1000 tracks (average of $iterations runs): ${averageTime.toStringAsFixed(2)}µs');
    print('Average time per track: ${(averageTime / 1000).toStringAsFixed(2)}µs');
  });
}

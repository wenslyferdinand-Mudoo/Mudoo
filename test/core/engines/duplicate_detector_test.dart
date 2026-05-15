import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/engines/duplicate_detector.dart';
import 'package:mudoo/models/audio_track.dart';

AudioTrack _track({
  required String id,
  required String path,
  required String title,
  required String artist,
  required int durationMs,
  int? bitrate,
  int? fileSize,
}) {
  return AudioTrack(
    id: id,
    path: path,
    title: title,
    artist: artist,
    durationMs: durationMs,
    bitrate: bitrate,
    fileSize: fileSize,
  );
}

void main() {
  group('DuplicateDetector', () {
    test('detects duplicate group via metadata fallback', () async {
      final detector = DuplicateDetector();
      final tracks = [
        _track(
          id: 'a',
          path: '/music/a.mp3',
          title: 'Hello',
          artist: 'Adele',
          durationMs: 180000,
          bitrate: 128,
          fileSize: null,
        ),
        _track(
          id: 'b',
          path: '/music/b.mp3',
          title: 'Hello',
          artist: 'Adele',
          durationMs: 180400,
          bitrate: 320,
          fileSize: null,
        ),
        _track(
          id: 'c',
          path: '/music/c.mp3',
          title: 'Skyfall',
          artist: 'Adele',
          durationMs: 240000,
          fileSize: null,
        ),
      ];

      final groups = await detector.detectDuplicates(tracks);

      expect(groups, isNotEmpty);
      expect(
        groups.any((g) => g.reason.contains('Titre + artiste + durée')),
        isTrue,
      );
      final fallbackGroup = groups.firstWhere(
        (g) => g.reason.contains('Titre + artiste + durée'),
      );
      expect(fallbackGroup.tracks.length, 2);
      expect(fallbackGroup.removeCandidates.length, 1);
      expect(fallbackGroup.keepTrack.id, 'b');
      expect(detector.countDuplicateTracks(groups), greaterThanOrEqualTo(1));
    });

    test('detects duplicate group via file hash', () async {
      final detector = DuplicateDetector();
      final tempDir = await Directory.systemTemp.createTemp('mudoo_dup_test_');
      try {
        final fileA = File('${tempDir.path}/same_a.mp3')
          ..writeAsStringSync('identical-audio-bytes');
        final fileB = File('${tempDir.path}/same_b.mp3')
          ..writeAsStringSync('identical-audio-bytes');

        final tracks = [
          _track(
            id: 'h1',
            path: fileA.path,
            title: 'Track One',
            artist: 'Artist X',
            durationMs: 200000,
            bitrate: 128,
            fileSize: fileA.lengthSync(),
          ),
          _track(
            id: 'h2',
            path: fileB.path,
            title: 'Track One (Copy)',
            artist: 'Artist X',
            durationMs: 200100,
            bitrate: 320,
            fileSize: fileB.lengthSync(),
          ),
        ];

        final groups = await detector.detectDuplicates(tracks);

        expect(groups, isNotEmpty);
        final hashGroup = groups.firstWhere(
          (g) => g.reason == 'Hash identique',
        );
        expect(hashGroup.tracks.length, 2);
        expect(hashGroup.keepTrack.id, 'h2');
      } finally {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    });
  });
}

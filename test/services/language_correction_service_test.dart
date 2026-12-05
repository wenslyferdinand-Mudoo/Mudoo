import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/audio_language/audio_analyzer.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/services/language_correction_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  late Directory testTempDirectory;

  setUpAll(() async {
    testTempDirectory = await Directory.systemTemp.createTemp(
      'mudoo_language_correction_test_',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
          if (call.method == 'getTemporaryDirectory') {
            return testTempDirectory.path;
          }
          throw MissingPluginException('Unsupported path_provider method: ${call.method}');
        });
  });

  tearDownAll(() async {
    await AudioAnalyzer().cleanup();
    await testTempDirectory.delete(recursive: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
  });
  late LanguageCorrectionService service;

  setUp(() {
    service = LanguageCorrectionService();
    service.persistenceEnabled = false;
  });

  tearDown(() {
    service.persistenceEnabled = true;
  });

  group('LanguageCorrectionService - Extended Rules Engine', () {
    test('L3: Lyrics analysis detects Creole from lyrics', () {
      final track = AudioTrack(
        id: '1',
        path: '/music/song.mp3',
        title: 'Test Song',
        artist: 'Test Artist',
        durationMs: 180000,
        lyrics: 'Lanmou se yon bagay bèl, mwen renmen ou anpil, nou tout zanmi',
      );

      final result = service.correctTrack(track);

      expect(result.language, 'ht');
      expect(result.languageConfidence, 0.80);
    });

    test('L3: Lyrics analysis detects French from lyrics', () {
      final track = AudioTrack(
        id: '2',
        path: '/music/song.mp3',
        title: 'Test Song',
        artist: 'Test Artist',
        durationMs: 180000,
        lyrics: 'Amour est une belle chose, je taime beaucoup, nous tous amis',
      );

      final result = service.correctTrack(track);

      expect(result.language, 'fr');
      expect(result.languageConfidence, greaterThan(0.70));
    });

    test('L4: Haitian artist origin alone is insufficient evidence', () {
      final track = AudioTrack(
        id: '3',
        path: '/music/song.mp3',
        title: 'Test Song',
        artist: 'Wyclef Jean',
        durationMs: 180000,
      );

      final result = service.correctTrack(track);

      expect(result.language, 'unknown');
      expect(result.languageConfidence, 0.0);
    });

    test('L4: French artist origin alone is insufficient evidence', () {
      final track = AudioTrack(
        id: '4',
        path: '/music/song.mp3',
        title: 'Test Song',
        artist: 'Stromae',
        durationMs: 180000,
      );

      final result = service.correctTrack(track);

      expect(result.language, 'unknown');
      expect(result.languageConfidence, 0.0);
    });

    test('L4: Spanish artist origin alone is insufficient evidence', () {
      final track = AudioTrack(
        id: '5',
        path: '/music/song.mp3',
        title: 'Test Song',
        artist: 'Bad Bunny',
        durationMs: 180000,
      );

      final result = service.correctTrack(track);

      expect(result.language, 'unknown');
      expect(result.languageConfidence, 0.0);
    });

    test('L7: Fallback to unknown when no language heuristics trigger', () {
      final track = AudioTrack(
        id: '6',
        path: '/music/12345.xyz',
        title: '12345',
        artist: '67890',
        durationMs: 180000,
      );

      final result = service.correctTrack(track);

      expect(result.language, 'unknown');
      expect(result.languageConfidence, 0.0);
    });

    test('Skip correction if already high confidence', () {
      final track = AudioTrack(
        id: '7',
        path: '/music/song.mp3',
        title: 'Test Song',
        artist: 'Test Artist',
        durationMs: 180000,
        language: 'en',
        languageConfidence: 0.90,
      );

      final result = service.correctTrack(track);

      expect(result.language, 'en');
      expect(result.languageConfidence, 0.90);
    });

    test('Do not override if new result is less confident', () {
      final track = AudioTrack(
        id: '8',
        path: '/music/song.mp3',
        title: 'Test Song',
        artist: 'Stromae',
        durationMs: 180000,
        language: 'zz',
        languageConfidence: 0.82,
      );

      final result = service.correctTrack(track);

      expect(result.language, 'zz');
      expect(result.languageConfidence, 0.82);
    });

    test('Text normalization handles accents and punctuation', () {
      final track = AudioTrack(
        id: '9',
        path: '/music/song.mp3',
        title: 'Test Song',
        artist: 'Test Artist',
        durationMs: 180000,
        lyrics: 'Cœur, vie, amour! Je t\'aime...',
      );

      final result = service.correctTrack(track);

      expect(result.language, 'fr');
    });
  });

  group('LanguageCorrectionService - Batch Correction', () {
    test('Batch correction processes all tracks', () async {
      final tracks = [
        AudioTrack(
          id: '1',
          path: '/music/song1.mp3',
          title: 'Song 1',
          artist: 'Wyclef',
          durationMs: 180000,
        ),
        AudioTrack(
          id: '2',
          path: '/music/song2.mp3',
          title: 'Song 2',
          artist: 'Stromae',
          durationMs: 180000,
        ),
        AudioTrack(
          id: '3',
          path: '/music/song3.mp3',
          title: 'Song 3',
          artist: 'Bad Bunny',
          durationMs: 180000,
        ),
      ];

      await service.initialize();
      final corrected = await service.correctAll(tracks);

      expect(corrected.map((track) => track.language), ['unknown', 'unknown', 'unknown']);
    });
  });
}

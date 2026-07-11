
import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/features/media_library/services/audio_categorizer.dart';

void main() {
  group('AudioCategorizer', () {
    test('detectLanguage should detect French correctly', () {
      final track = AudioTrack(
        id: '1',
        path: '/path/to/song.mp3',
        title: 'Ciel', // In _frenchWords, not in _creoleWords
        artist: 'None',
        genre: 'Pop',
        durationMs: 1000,
      );

      expect(AudioCategorizer.detectLanguage(track), equals(AudioCategorizer.langFrench));
    });

    test('detectLanguage should detect Spanish correctly', () {
      final track = AudioTrack(
        id: '1-sp',
        path: '/path/to/song.mp3',
        title: 'Vida', // In _spanishWords, not in _creoleWords
        artist: 'None',
        genre: 'Pop',
        durationMs: 1000,
      );

      expect(AudioCategorizer.detectLanguage(track), equals(AudioCategorizer.langSpanish));
    });

    test('detectLanguage should detect Haitian Creole based on genre', () {
      final track = AudioTrack(
        id: '2',
        path: '/path/to/song.mp3',
        title: 'Title',
        artist: 'Artist',
        genre: 'Compas',
        durationMs: 1000,
      );

      expect(AudioCategorizer.detectLanguage(track), equals(AudioCategorizer.langCreoleHaitian));
    });

    test('detectStyle should detect style correctly', () {
      final track = AudioTrack(
        id: '3',
        path: '/path/to/song.mp3',
        title: 'Gospel Song',
        artist: 'Artist',
        genre: 'Religious',
        durationMs: 1000,
      );

      expect(AudioCategorizer.detectStyle(track), equals('Gospel/Spirituel'));
    });

    test('detectStyle should handle hip-hop and hip hop correctly', () {
      final track1 = AudioTrack(
        id: '5',
        path: '/path/to/song.mp3',
        title: 'Hip-Hop Track',
        artist: 'Artist',
        genre: 'Rap',
        durationMs: 1000,
      );
      final track2 = AudioTrack(
        id: '6',
        path: '/path/to/song.mp3',
        title: 'Hip Hop Track',
        artist: 'Artist',
        genre: 'Rap',
        durationMs: 1000,
      );

      expect(AudioCategorizer.detectStyle(track1), equals('Rap/Hip-Hop'));
      expect(AudioCategorizer.detectStyle(track2), equals('Rap/Hip-Hop'));
    });

    test('detectLanguage should handle accented characters correctly', () {
      final track = AudioTrack(
        id: '4',
        path: '/path/to/song.mp3',
        title: 'Cœur', // With ligature/accent
        artist: 'Zanmi', // Haitian Creole word
        genre: 'Pop',
        durationMs: 1000,
      );

      // Should detect Haitian Creole because 'zanmi' is in _creoleWords
      expect(AudioCategorizer.detectLanguage(track), equals(AudioCategorizer.langCreoleHaitian));
    });
  });
}

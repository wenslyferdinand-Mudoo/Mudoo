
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

    test('detectLanguage should not have false positives for substrings', () {
      final track = AudioTrack(
        id: 'false-pos',
        path: '/path/to/song.mp3',
        title: 'Soul', // Contains 'ou' but 'ou' is a word in _creoleWords
        artist: 'None',
        genre: 'R&B',
        durationMs: 1000,
      );

      // 'ou' is in _creoleWords.
      // Old implementation would have detected Creole Haitian because 'Soul'.contains('ou').
      // New implementation uses whole-word matching via Set intersection.
      expect(AudioCategorizer.detectLanguage(track), equals(AudioCategorizer.langUnknown));
    });

    test('detectLanguage should handle accented characters correctly', () {
      final track = AudioTrack(
        id: 'accents',
        path: '/path/to/song.mp3',
        title: 'Bèl mizik', // In _creoleWords
        artist: 'None',
        genre: 'Pop',
        durationMs: 1000,
      );

      expect(AudioCategorizer.detectLanguage(track), equals(AudioCategorizer.langCreoleHaitian));
    });
  });
}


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

    test('detectLanguage should not have false positives for Creole with "soul"', () {
      final track = AudioTrack(
        id: '4',
        path: '/path/to/song.mp3',
        title: 'Soul Music', // "ou" is a substring of "soul", but not a word
        artist: 'Artist',
        genre: 'Soul',
        durationMs: 1000,
      );

      // Previously, this might have returned langCreoleHaitian because "ou" is in _creoleWords
      // and combined.contains('ou') would be true for "soul music artist".
      // Now it should return langEnglish or langUnknown if 'soul' is not in English words.
      final result = AudioCategorizer.detectLanguage(track);
      expect(result, isNot(equals(AudioCategorizer.langCreoleHaitian)));
    });

    test('detectLanguage should detect Creole with whole word "ou"', () {
      final track = AudioTrack(
        id: '5',
        path: '/path/to/song.mp3',
        title: 'Mwen renmen ou',
        artist: 'Artist',
        genre: 'Pop',
        durationMs: 1000,
      );

      expect(AudioCategorizer.detectLanguage(track), equals(AudioCategorizer.langCreoleHaitian));
    });
  });
}

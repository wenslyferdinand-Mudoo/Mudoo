import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/logger.dart' as core_logger;
import 'package:mudoo/utils/logger.dart' as utils_logger;

void main() {
  group('Logger Privacy and Sanitization Tests', () {
    test('Email addresses are redacted', () {
      const msg = 'User with email test.user@example.com logged in';
      final coreSanitized = core_logger.Logger.sanitizeForTesting(msg);
      final utilsSanitized = utils_logger.Logger.sanitizeForTesting(msg);

      expect(coreSanitized, contains('[EMAIL]'));
      expect(coreSanitized, isNot(contains('test.user@example.com')));
      expect(utilsSanitized, contains('[EMAIL]'));
      expect(utilsSanitized, isNot(contains('test.user@example.com')));
    });

    test('Absolute and relative file/database paths are redacted', () {
      const msg1 = 'Database initialized at /data/user/0/com.mudoo/app_flutter/mudoo.db';
      const msg2 = 'Saved cover art to C:\\Users\\Name\\AppData\\Local\\covers\\art.jpg';

      final coreSanitized1 = core_logger.Logger.sanitizeForTesting(msg1);
      final coreSanitized2 = core_logger.Logger.sanitizeForTesting(msg2);

      expect(coreSanitized1, contains('[PATH]'));
      expect(coreSanitized1, isNot(contains('/data/user/0/com.mudoo/app_flutter/')));
      expect(coreSanitized2, contains('[PATH]'));
      expect(coreSanitized2, isNot(contains('C:\\Users\\Name')));
    });

    test('Track file names with audio/image extensions are redacted', () {
      const msg = 'Playing audio file my_favorite_song_123.mp3 from directory';
      final coreSanitized = core_logger.Logger.sanitizeForTesting(msg);

      expect(coreSanitized, contains('[FILE]'));
      expect(coreSanitized, isNot(contains('my_favorite_song_123.mp3')));
    });

    test('API keys, bearer tokens, secrets, and credentials are redacted', () {
      const msg1 = 'Auth error with token: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9';
      const msg2 = 'Connecting using api_key = abc123xyz_secret_key';

      final coreSanitized1 = core_logger.Logger.sanitizeForTesting(msg1);
      final coreSanitized2 = core_logger.Logger.sanitizeForTesting(msg2);

      expect(coreSanitized1, contains('[REDACTED_CREDENTIALS]'));
      expect(coreSanitized1, isNot(contains('eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9')));
      expect(coreSanitized2, contains('[REDACTED_CREDENTIALS]'));
      expect(coreSanitized2, isNot(contains('abc123xyz_secret_key')));
    });

    test('Song and playlist titles in logging triggers are redacted', () {
      const msg1 = 'successfully fetched and cached cover for Thriller - Michael Jackson';
      const msg2 = 'Enrichment failed for track Bohemian Rhapsody';
      const msg3 = 'Playlist Chill Vibes created successfully';

      final coreSanitized1 = core_logger.Logger.sanitizeForTesting(msg1);
      final coreSanitized2 = core_logger.Logger.sanitizeForTesting(msg2);
      final coreSanitized3 = core_logger.Logger.sanitizeForTesting(msg3);

      expect(coreSanitized1, contains('[REDACTED_DATA]'));
      expect(coreSanitized1, isNot(contains('Thriller - Michael Jackson')));

      expect(coreSanitized2, contains('[REDACTED_DATA]'));
      expect(coreSanitized2, isNot(contains('Bohemian Rhapsody')));

      expect(coreSanitized3, contains('[REDACTED_DATA]'));
      expect(coreSanitized3, isNot(contains('Chill Vibes')));
    });

    test('AI prompts, answers, and search queries are redacted', () {
      const msg1 = 'Gemma AI prompt: Recommend songs like Imagine';
      const msg2 = 'User searched for query: Taylor Swift hits';

      final coreSanitized1 = core_logger.Logger.sanitizeForTesting(msg1);
      final coreSanitized2 = core_logger.Logger.sanitizeForTesting(msg2);

      expect(coreSanitized1, contains('[REDACTED_DATA]'));
      expect(coreSanitized1, isNot(contains('Recommend songs like Imagine')));

      expect(coreSanitized2, contains('[REDACTED_DATA]'));
      expect(coreSanitized2, isNot(contains('Taylor Swift hits')));
    });

    test('UUIDs, device IDs, and user IDs are redacted', () {
      const msg1 = 'Session transferred to device f81d4fae-7dec-11d0-a765-00a0c91e6bf6';
      const msg2 = 'Session started for user uid_6f1947b4';

      final coreSanitized1 = core_logger.Logger.sanitizeForTesting(msg1);
      final coreSanitized2 = core_logger.Logger.sanitizeForTesting(msg2);

      expect(coreSanitized1, contains('[REDACTED_ID]'));
      expect(coreSanitized1, isNot(contains('f81d4fae-7dec-11d0-a765-00a0c91e6bf6')));

      expect(coreSanitized2, contains('[REDACTED_ID]'));
      expect(coreSanitized2, isNot(contains('uid_6f1947b4')));
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/logger.dart' as core_logger;
import 'package:mudoo/utils/logger.dart' as utils_logger;

void main() {
  group('Privacy Hardening - Log Scrubbing', () {
    test('Should redact emails from both Logger classes', () {
      const emailLog = 'User wensly@example.com logged in.';

      final coreSanitized = core_logger.Logger.sanitize(emailLog);
      final utilsSanitized = utils_logger.Logger.sanitize(emailLog);

      expect(coreSanitized, equals('User [REDACTED_EMAIL] logged in.'));
      expect(utilsSanitized, equals('User [REDACTED_EMAIL] logged in.'));
    });

    test('Should redact Unix and Windows absolute/sensitive paths', () {
      const unixPathLog = 'Error reading file at /Users/john_doe/Music/song.mp3';
      const winPathLog = r'Error reading file at C:\Users\john_doe\Music\song.mp3';
      const storageLog = 'Database stored at /data/user/0/com.mudoo.app/app_flutter/mudoo.db';

      expect(core_logger.Logger.sanitize(unixPathLog), contains('[REDACTED_PATH]'));
      expect(utils_logger.Logger.sanitize(unixPathLog), contains('[REDACTED_PATH]'));

      expect(core_logger.Logger.sanitize(winPathLog), contains('[REDACTED_PATH]'));
      expect(utils_logger.Logger.sanitize(winPathLog), contains('[REDACTED_PATH]'));

      expect(core_logger.Logger.sanitize(storageLog), contains('[REDACTED_PATH]'));
      expect(utils_logger.Logger.sanitize(storageLog), contains('[REDACTED_PATH]'));
    });

    test('Should redact media and db file names with extension', () {
      const musicFile = 'Parsing file track_abc123.mp3';
      const dbFile = 'Database name is mudoo_prod.sqlite';

      expect(core_logger.Logger.sanitize(musicFile), equals('Parsing file [REDACTED_FILE]'));
      expect(utils_logger.Logger.sanitize(dbFile), equals('Database name is [REDACTED_FILE]'));
    });

    test('Should redact authorization details, tokens and keys', () {
      const apiLog = 'API Request completed with API_KEY: AIzaSyD-abc123xyz';
      const bearerLog = 'Sending auth header Bearer: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9';
      const secretLog = 'Decryption secret = super_secure_123';

      expect(core_logger.Logger.sanitize(apiLog), contains('[REDACTED_AUTH]'));
      expect(utils_logger.Logger.sanitize(bearerLog), contains('[REDACTED_AUTH]'));
      expect(core_logger.Logger.sanitize(secretLog), contains('[REDACTED_AUTH]'));
    });

    test('Should redact 32+ char hex hashes', () {
      const hexLog = 'Generated file hash is d3b07384d113edec49eaa6238ad5ff00';
      expect(core_logger.Logger.sanitize(hexLog), equals('Generated file hash is [REDACTED_HEX]'));
    });

    test('Should redact track names under track and playlist logging patterns', () {
      const insertLog = 'Track inserted/updated: Bohemian Rhapsody';
      const playedLog = 'Track added to recently played: Hotel California';
      const favoriteAddLog = 'Track added to favorites: Stayin Alive';
      const favoriteRemoveLog = 'Track removed from favorites: Yesterday';
      const analyticsLog = 'Analytics: song_played - Imagine';
      const playlistLog = 'Playlist created: Summer Vibes 2026';
      const captureLog = 'Started audio capture for fingerprinting: capture_9988';

      expect(core_logger.Logger.sanitize(insertLog), equals('Track inserted/updated: [REDACTED_TITLE]'));
      expect(utils_logger.Logger.sanitize(playedLog), equals('Track added to recently played: [REDACTED_TITLE]'));
      expect(core_logger.Logger.sanitize(favoriteAddLog), equals('Track added to favorites: [REDACTED_TITLE]'));
      expect(utils_logger.Logger.sanitize(favoriteRemoveLog), equals('Track removed from favorites: [REDACTED_TITLE]'));
      expect(core_logger.Logger.sanitize(analyticsLog), equals('Analytics: song_played - [REDACTED_TITLE]'));
      expect(utils_logger.Logger.sanitize(playlistLog), equals('Playlist created: [REDACTED_PLAYLIST]'));
      expect(core_logger.Logger.sanitize(captureLog), equals('Started audio capture for fingerprinting: [REDACTED_ID]'));
    });

    test('Should redact prompt context content in Gemma/AI queries', () {
      const promptLog = 'GemmaInference: Run infer with prompt: "Recommend similar music to "Bohemian Rhapsody" by Queen. Current mood: Happy."';
      final resultLog = core_logger.Logger.sanitize(promptLog);

      expect(resultLog, contains('[REDACTED_AI_CONTENT]'));
      expect(resultLog, not(contains('Bohemian Rhapsody')));
    });
  });
}

// Custom matcher to represent non-containment
Matcher not(Matcher matcher) => _NotMatcher(matcher);

class _NotMatcher extends Matcher {
  final Matcher _matcher;
  _NotMatcher(this._matcher);

  @override
  bool matches(dynamic item, Map matchState) => !_matcher.matches(item, matchState);

  @override
  Description describe(Description description) => description.add('not ').addDescriptionOf(_matcher);
}

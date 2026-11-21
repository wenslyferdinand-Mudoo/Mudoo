import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/database/database_preflight.dart';

void main() {
  group('DatabasePreflight', () {
    test('missing file is reported without attempting to open SQLite', () async {
      var openAttempted = false;
      final preflight = DatabasePreflight(
        fileExists: (_) async => false,
        openReadOnly: (_) async {
          openAttempted = true;
          throw StateError('must not open a missing file');
        },
      );

      final result = await preflight.inspectExistingDatabase('/missing/mudoo.db');

      expect(result.status, DatabasePreflightStatus.missing);
      expect(result.schema, isNull);
      expect(result.userVersion, isNull);
      expect(result.requiresManualReview, isTrue);
      expect(openAttempted, isFalse);
    });


    test('filesystem inspection failure is reported as unreadable', () async {
      var openAttempted = false;
      final preflight = DatabasePreflight(
        fileExists: (_) async => throw StateError('filesystem unavailable'),
        openReadOnly: (_) async {
          openAttempted = true;
          throw StateError('must not reach SQLite');
        },
      );

      final result = await preflight.inspectExistingDatabase('/fixture/mudoo.db');

      expect(result.status, DatabasePreflightStatus.unreadable);
      expect(result.error, contains('filesystem unavailable'));
      expect(openAttempted, isFalse);
    });

    test('open failure is reported as unreadable, never treated as empty', () async {
      final preflight = DatabasePreflight(
        fileExists: (_) async => true,
        openReadOnly: (_) async => throw StateError('read-only open failed'),
      );

      final result = await preflight.inspectExistingDatabase('/fixture/mudoo.db');

      expect(result.status, DatabasePreflightStatus.unreadable);
      expect(result.error, contains('read-only open failed'));
      expect(result.requiresManualReview, isTrue);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/services/scan_reconciliation_policy.dart';

void main() {
  group('ScanReconciliationPolicy.canReconcileMissingTracks', () {
    bool canReconcile({
      bool requested = true,
      bool incremental = false,
      bool customPathsProvided = false,
      bool discoveryComplete = true,
      bool cancelled = false,
      bool hasErrors = false,
    }) {
      return ScanReconciliationPolicy.canReconcileMissingTracks(
        requested: requested,
        incremental: incremental,
        customPathsProvided: customPathsProvided,
        discoveryComplete: discoveryComplete,
        cancelled: cancelled,
        hasErrors: hasErrors,
      );
    }

    test('allows only an explicitly requested complete full scan', () {
      expect(canReconcile(), isTrue);
    });

    test('is disabled by default unless explicitly requested', () {
      expect(canReconcile(requested: false), isFalse);
    });

    test('never reconciles an incremental scan', () {
      expect(canReconcile(incremental: true), isFalse);
    });

    test('never reconciles a scan limited to custom paths', () {
      expect(canReconcile(customPathsProvided: true), isFalse);
    });

    test('never reconciles incomplete filesystem discovery', () {
      expect(canReconcile(discoveryComplete: false), isFalse);
    });

    test('never reconciles after cancellation', () {
      expect(canReconcile(cancelled: true), isFalse);
    });

    test('never reconciles if any file or directory operation failed', () {
      expect(canReconcile(hasErrors: true), isFalse);
    });
  });

  group('ScanReconciliationPolicy.isWithinScannedRoots', () {
    test('accepts a file nested under a scanned root', () {
      expect(
        ScanReconciliationPolicy.isWithinScannedRoots(
          candidatePath: '/storage/emulated/0/Music/Rap/song.mp3',
          roots: ['/storage/emulated/0/Music'],
        ),
        isTrue,
      );
    });

    test('rejects a file in a sibling directory', () {
      expect(
        ScanReconciliationPolicy.isWithinScannedRoots(
          candidatePath: '/storage/emulated/0/Downloads/song.mp3',
          roots: ['/storage/emulated/0/Music'],
        ),
        isFalse,
      );
    });

    test('rejects a path that only shares the root prefix', () {
      expect(
        ScanReconciliationPolicy.isWithinScannedRoots(
          candidatePath: '/storage/emulated/0/Music-Backup/song.mp3',
          roots: ['/storage/emulated/0/Music'],
        ),
        isFalse,
      );
    });

    test('supports multiple independent scanned roots', () {
      expect(
        ScanReconciliationPolicy.isWithinScannedRoots(
          candidatePath: '/storage/emulated/0/Podcasts/episode.mp3',
          roots: [
            '/storage/emulated/0/Music',
            '/storage/emulated/0/Podcasts',
          ],
        ),
        isTrue,
      );
    });
  });
}

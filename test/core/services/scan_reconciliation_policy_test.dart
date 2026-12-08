import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/core/services/scan_reconciliation_policy.dart';

void main() {
  group('ScanReconciliationPolicy.canReconcile', () {
    test('allows a complete non-incremental scan with a scanned root', () {
      expect(
        ScanReconciliationPolicy.canReconcile(
          incremental: false,
          cancelled: false,
          discoveryComplete: true,
          processingComplete: true,
          rootCount: 1,
        ),
        isTrue,
      );
    });

    test('blocks incremental, cancelled, incomplete and empty-root scans', () {
      final base = <String, Object>{
        'incremental': false,
        'cancelled': false,
        'discoveryComplete': true,
        'processingComplete': true,
        'rootCount': 1,
      };

      for (final override in <Map<String, Object>>[
        {'incremental': true},
        {'cancelled': true},
        {'discoveryComplete': false},
        {'processingComplete': false},
        {'rootCount': 0},
      ]) {
        final values = {...base, ...override};
        expect(
          ScanReconciliationPolicy.canReconcile(
            incremental: values['incremental']! as bool,
            cancelled: values['cancelled']! as bool,
            discoveryComplete: values['discoveryComplete']! as bool,
            processingComplete: values['processingComplete']! as bool,
            rootCount: values['rootCount']! as int,
          ),
          isFalse,
          reason: 'Expected rejection for $override',
        );
      }
    });
  });

  group('ScanReconciliationPolicy.stalePaths', () {
    test('limits deletion candidates to the scanned directory', () {
      final stale = ScanReconciliationPolicy.stalePaths(
        existingPaths: const [
          '/storage/emulated/0/Music/old.mp3',
          '/storage/emulated/0/Podcasts/keep.mp3',
          '/storage/emulated/0/Music/Sub/also_old.flac',
        ],
        foundPaths: const {'/storage/emulated/0/Music/current.mp3'},
        scannedRoots: const ['/storage/emulated/0/Music'],
      );

      expect(
        stale,
        equals({
          '/storage/emulated/0/Music/old.mp3',
          '/storage/emulated/0/Music/Sub/also_old.flac',
        }),
      );
    });

    test('does not treat sibling prefixes as descendants', () {
      final stale = ScanReconciliationPolicy.stalePaths(
        existingPaths: const [
          '/storage/emulated/0/Music-old/keep.mp3',
          '/storage/emulated/0/Music/old.mp3',
        ],
        foundPaths: const {},
        scannedRoots: const ['/storage/emulated/0/Music'],
      );

      expect(stale, equals({'/storage/emulated/0/Music/old.mp3'}));
    });

    test('normalizes separators and refuses empty roots', () {
      expect(
        ScanReconciliationPolicy.stalePaths(
          existingPaths: const [r'C:\Music\old.mp3'],
          foundPaths: const {},
          scannedRoots: const [r'C:\Music'],
        ),
        equals({r'C:\Music\old.mp3'}),
      );
      expect(
        ScanReconciliationPolicy.stalePaths(
          existingPaths: const ['/Music/old.mp3'],
          foundPaths: const {},
          scannedRoots: const [],
        ),
        isEmpty,
      );
    });

    test('matches found paths after separator normalization', () {
      expect(
        ScanReconciliationPolicy.stalePaths(
          existingPaths: const [r'C:\\Music\\current.mp3'],
          foundPaths: const {r'C:/Music/current.mp3'},
          scannedRoots: const [r'C:\\Music'],
        ),
        isEmpty,
      );
    });

    test('preserves files found during the scan', () {
      expect(
        ScanReconciliationPolicy.stalePaths(
          existingPaths: const ['/Music/current.mp3'],
          foundPaths: const {'/Music/current.mp3'},
          scannedRoots: const ['/Music'],
        ),
        isEmpty,
      );
    });
  });
}

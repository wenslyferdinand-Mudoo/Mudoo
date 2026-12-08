import 'package:path/path.dart' as p;

/// Conservative rules for deleting database records after a filesystem scan.
///
/// Reconciliation is opt-in and only safe when the scan covered every
/// configured root without cancellation, skipped subtrees, or processing
/// errors. Callers must additionally restrict deletion to those roots.
class ScanReconciliationPolicy {
  const ScanReconciliationPolicy._();

  static bool canReconcileMissingTracks({
    required bool requested,
    required bool incremental,
    required bool customPathsProvided,
    required bool discoveryComplete,
    required bool cancelled,
    required bool hasErrors,
  }) {
    return requested &&
        !incremental &&
        !customPathsProvided &&
        discoveryComplete &&
        !cancelled &&
        !hasErrors;
  }

  /// Returns true only when [candidatePath] is a descendant of a scanned
  /// root. Prefix lookalikes (for example /Music-Backup) are not descendants
  /// of /Music.
  static bool isWithinScannedRoots({
    required String candidatePath,
    required Iterable<String> roots,
  }) {
    final candidate = p.normalize(p.absolute(candidatePath));
    return roots.any((root) {
      final normalizedRoot = p.normalize(p.absolute(root));
      return p.isWithin(normalizedRoot, candidate);
    });
  }
}

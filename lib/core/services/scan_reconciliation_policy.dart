/// Pure safety policy for post-scan reconciliation.
///
/// Deletion is allowed only when discovery and processing completed without
/// errors, the scan was not cancelled, and at least one root was actually
/// scanned. Candidate paths are restricted to those roots.
class ScanReconciliationPolicy {
  const ScanReconciliationPolicy._();

  static bool canReconcile({
    required bool incremental,
    required bool cancelled,
    required bool discoveryComplete,
    required bool processingComplete,
    required int rootCount,
  }) {
    return !incremental &&
        !cancelled &&
        discoveryComplete &&
        processingComplete &&
        rootCount > 0;
  }

  /// Returns only missing paths contained by one of [scannedRoots].
  ///
  /// Path comparisons are lexical and separator-normalized. Symlinks are not
  /// followed by MediaScannerService, so this policy does not resolve links.
  static Set<String> stalePaths({
    required Iterable<String> existingPaths,
    required Set<String> foundPaths,
    required Iterable<String> scannedRoots,
  }) {
    final roots = scannedRoots
        .map(_normalize)
        .where((path) => path.isNotEmpty)
        .toList(growable: false);

    if (roots.isEmpty) return <String>{};
    final normalizedFoundPaths = foundPaths.map(_normalize).toSet();

    return existingPaths.where((path) {
      final normalizedPath = _normalize(path);
      if (normalizedFoundPaths.contains(normalizedPath)) return false;
      return roots.any((root) => _isWithinRoot(normalizedPath, root));
    }).toSet();
  }

  static String _normalize(String path) {
    var normalized = path.replaceAll('\\', '/');
    while (normalized.length > 1 && normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  static bool _isWithinRoot(String path, String root) {
    if (path == root) return true;
    final prefix = root.endsWith('/') ? root : '$root/';
    return path.startsWith(prefix);
  }
}

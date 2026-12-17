import 'dart:io';
import '../../utils/logger.dart';

/// A scanned Dart file entry.
class ScannedFile {
  final String path;
  final String relativePath;
  final int lineCount;
  final String layer; // ui / core_engine / services / tests / other
  final List<String> imports;
  final bool isEmpty;

  const ScannedFile({
    required this.path,
    required this.relativePath,
    required this.lineCount,
    required this.layer,
    required this.imports,
    required this.isEmpty,
  });
}

/// Full project scan result.
class ProjectScanResult {
  final int totalFiles;
  final int totalLines;
  final List<ScannedFile> files;
  final List<String> orphanedFiles; // files imported by no one
  final List<String> emptyFiles;
  final Map<String, int> layerDistribution;
  final DateTime scannedAt;

  ProjectScanResult({
    required this.totalFiles,
    required this.totalLines,
    required this.files,
    required this.orphanedFiles,
    required this.emptyFiles,
    required this.layerDistribution,
  }) : scannedAt = DateTime.now();

  bool get hasOrphanedFiles => orphanedFiles.isNotEmpty;
  bool get hasEmptyFiles => emptyFiles.isNotEmpty;
}

/// Phase 1 — Project Scanner.
/// Walks the entire lib/ directory, classifies each Dart file by layer,
/// detects orphaned/empty files, and produces a [ProjectScanResult].
class ProjectScanner {
  final String projectPath;

  ProjectScanner({required this.projectPath});

  String get _libPath => '$projectPath/lib';

  // ── Public API ─────────────────────────────────────────────

  Future<ProjectScanResult> scan() async {
    Logger.info('ProjectScanner: scanning $projectPath ...');
    final sw = Stopwatch()..start();

    final dartFiles = await _collectDartFiles();
    final scanned = <ScannedFile>[];
    final allImports = <String>{};

    for (final file in dartFiles) {
      final entry = await _scanFile(file);
      scanned.add(entry);
      allImports.addAll(entry.imports);
    }

    final orphaned = _detectOrphaned(scanned, allImports);
    final empty = scanned
        .where((f) => f.isEmpty)
        .map((f) => f.relativePath)
        .toList();
    final dist = _computeDistribution(scanned);
    final totalLines = scanned.fold(0, (sum, f) => sum + f.lineCount);

    sw.stop();
    Logger.info(
      'ProjectScanner: ${scanned.length} files | $totalLines lines | '
      '${orphaned.length} orphaned | ${empty.length} empty '
      '(${sw.elapsedMilliseconds}ms)',
    );

    return ProjectScanResult(
      totalFiles: scanned.length,
      totalLines: totalLines,
      files: scanned,
      orphanedFiles: orphaned,
      emptyFiles: empty,
      layerDistribution: dist,
    );
  }

  // ── Internals ──────────────────────────────────────────────

  Future<List<File>> _collectDartFiles() async {
    final lib = Directory(_libPath);
    if (!lib.existsSync()) return [];
    return lib
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.contains('.g.dart'))
        .where((f) => !f.path.contains('.freezed.dart'))
        .toList();
  }

  Future<ScannedFile> _scanFile(File file) async {
    final content = await file.readAsString();
    final lines = content.split('\n');
    final imports = _extractImports(content);
    final relative = file.path
        .replaceAll(projectPath, '')
        .replaceAll('\\', '/');

    return ScannedFile(
      path: file.path,
      relativePath: relative,
      lineCount: lines.length,
      layer: _classifyLayer(relative),
      imports: imports,
      isEmpty: content.trim().isEmpty || lines.length < 5,
    );
  }

  List<String> _extractImports(String content) {
    final pattern = RegExp(r"import\s+'([^']+)'");
    return pattern.allMatches(content).map((m) => m.group(1)!).toList();
  }

  String _classifyLayer(String relativePath) {
    final lower = relativePath.toLowerCase();
    if (lower.contains('core_engine')) return 'core_engine';
    if (lower.contains('/ui/') ||
        lower.contains('screen') ||
        lower.contains('widget') ||
        lower.contains('page')) {
      return 'ui';
    }
    if (lower.contains('service')) return 'services';
    if (lower.contains('model')) return 'models';
    if (lower.contains('/ai/')) return 'ai';
    if (lower.contains('util') || lower.contains('helper')) return 'utils';
    if (lower.contains('test')) return 'tests';
    return 'other';
  }

  List<String> _detectOrphaned(
    List<ScannedFile> files,
    Set<String> allImports,
  ) {
    // A file is orphaned if its relative path is not imported by any other file
    // and it's not main.dart or a known barrel file
    return files
        .where((f) {
          if (f.relativePath.contains('main.dart')) return false;
          if (f.relativePath.contains('core_engine.dart')) return false;
          final fileName = f.relativePath.split('/').last;
          final isImported = allImports.any(
            (imp) => imp.contains(fileName.replaceAll('.dart', '')),
          );
          return !isImported && f.layer != 'tests';
        })
        .map((f) => f.relativePath)
        .toList();
  }

  Map<String, int> _computeDistribution(List<ScannedFile> files) {
    final dist = <String, int>{};
    for (final f in files) {
      dist[f.layer] = (dist[f.layer] ?? 0) + 1;
    }
    return dist;
  }
}

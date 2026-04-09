import 'dart:io';
import 'project_scanner.dart';
import '../../utils/logger.dart';

/// A quality issue found in a single file.
class QualityIssue {
  final String file;
  final String category;
  final String description;
  final bool autoFixable;
  final String? suggestedFix;

  const QualityIssue({
    required this.file,
    required this.category,
    required this.description,
    this.autoFixable = false,
    this.suggestedFix,
  });

  @override
  String toString() =>
      '[${autoFixable ? "AUTO" : "MANUAL"}] $category — $description';
}

/// Quality analysis result across the project.
class CodeQualityResult {
  final List<QualityIssue> issues;
  final int autoFixableCount;
  final int manualReviewCount;
  final DateTime analyzedAt;

  CodeQualityResult({required this.issues})
    : autoFixableCount = issues.where((i) => i.autoFixable).length,
      manualReviewCount = issues.where((i) => !i.autoFixable).length,
      analyzedAt = DateTime.now();

  List<QualityIssue> get autoFixable =>
      issues.where((i) => i.autoFixable).toList();

  List<QualityIssue> issuesForFile(String path) =>
      issues.where((i) => i.file == path).toList();
}

/// Phase 3 — Code Quality Analyzer.
/// Scans for null safety risks, async leaks, print() usage,
/// missing error handling, and stream disposal issues.
/// SAFE AUTO-FIX: only reports — never modifies files autonomously.
class CodeQualityAnalyzer {
  static final _printPattern = RegExp(r'\bprint\s*\(');
  static final _bangNullPattern = RegExp(r'!\.');
  static final _streamNotDisposed = RegExp(r'StreamController\s*<');
  static final _catchEmptyPattern = RegExp(r'catch\s*\([^)]*\)\s*\{\s*\}');
  static final _heavyInBuildPattern = RegExp(r'void build\b.*\{[^}]*for\s*\(');

  // ── Public API ─────────────────────────────────────────────

  Future<CodeQualityResult> analyze(ProjectScanResult scan) async {
    Logger.info('CodeQualityAnalyzer: analyzing ${scan.totalFiles} files...');
    final issues = <QualityIssue>[];

    for (final file in scan.files) {
      if (file.layer == 'tests') continue;
      final content = _read(file.path);
      if (content == null) continue;

      _checkPrint(file, content, issues);
      _checkNullBang(file, content, issues);
      _checkEmptyCatch(file, content, issues);
      _checkStreamDisposal(file, content, issues);
      _checkHeavyBuild(file, content, issues);
    }

    final result = CodeQualityResult(issues: issues);
    Logger.info(
      'CodeQualityAnalyzer: ${result.issues.length} issues — '
      '${result.autoFixableCount} auto-fixable, '
      '${result.manualReviewCount} manual',
    );
    return result;
  }

  // ── Checks ─────────────────────────────────────────────────

  void _checkPrint(ScannedFile file, String content, List<QualityIssue> out) {
    final matches = _printPattern.allMatches(content).length;
    if (matches > 0) {
      out.add(
        QualityIssue(
          file: file.relativePath,
          category: 'DEBUG_OUTPUT',
          description: '$matches print() call(s) found — use Logger instead',
          autoFixable: true,
          suggestedFix: 'Replace print() with Logger.debug() or Logger.info()',
        ),
      );
    }
  }

  void _checkNullBang(
    ScannedFile file,
    String content,
    List<QualityIssue> out,
  ) {
    final count = _bangNullPattern.allMatches(content).length;
    if (count > 3) {
      out.add(
        QualityIssue(
          file: file.relativePath,
          category: 'NULL_SAFETY_RISK',
          description:
              '$count null-bang (!.) operators — potential null crash risk',
          autoFixable: false,
          suggestedFix: 'Replace !. with ?. or explicit null guards',
        ),
      );
    }
  }

  void _checkEmptyCatch(
    ScannedFile file,
    String content,
    List<QualityIssue> out,
  ) {
    if (_catchEmptyPattern.hasMatch(content)) {
      out.add(
        QualityIssue(
          file: file.relativePath,
          category: 'EMPTY_CATCH',
          description:
              'Empty catch block found — errors are silently swallowed',
          autoFixable: false,
          suggestedFix: 'Add Logger.error(e, st) inside every catch block',
        ),
      );
    }
  }

  void _checkStreamDisposal(
    ScannedFile file,
    String content,
    List<QualityIssue> out,
  ) {
    final hasStream = _streamNotDisposed.hasMatch(content);
    final hasDispose =
        content.contains('.close()') ||
        content.contains('dispose()') ||
        content.contains('@override') && content.contains('dispose');

    if (hasStream && !hasDispose) {
      out.add(
        QualityIssue(
          file: file.relativePath,
          category: 'STREAM_LEAK',
          description: 'StreamController created but no .close() detected',
          autoFixable: false,
          suggestedFix: 'Call streamController.close() in dispose()',
        ),
      );
    }
  }

  void _checkHeavyBuild(
    ScannedFile file,
    String content,
    List<QualityIssue> out,
  ) {
    if (file.layer != 'ui') return;
    if (_heavyInBuildPattern.hasMatch(content)) {
      out.add(
        QualityIssue(
          file: file.relativePath,
          category: 'HEAVY_BUILD',
          description:
              'Loop detected inside build() method — may cause frame drops',
          autoFixable: false,
          suggestedFix: 'Move computation to initState() or a provider',
        ),
      );
    }
  }

  // ── Helpers ────────────────────────────────────────────────

  String? _read(String path) {
    try {
      return File(path).readAsStringSync();
    } catch (_) {
      return null;
    }
  }
}

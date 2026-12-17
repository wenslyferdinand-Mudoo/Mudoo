import 'dart:io';
import '../../utils/logger.dart';

/// Severity level of a Flutter analysis issue.
enum IssueSeverity { error, warning, info }

/// Category assigned by the parser for routing to fix strategies.
enum IssueCategory {
  lint, // standard lint rule (prefer_*, use_*, etc.)
  spelling, // cspell / unknown word
  unusedCode, // unused_field, unused_import, unused_local_variable
  importMissing, // could not resolve import
  deprecation, // deprecated API usage
  typeError, // type mismatch / null safety
  other,
}

/// A single parsed issue from `flutter analyze` output.
class AnalysisIssue {
  final IssueSeverity severity;
  final IssueCategory category;
  final String message;
  final String filePath;
  final int line;
  final int column;
  final String rule;

  const AnalysisIssue({
    required this.severity,
    required this.category,
    required this.message,
    required this.filePath,
    required this.line,
    required this.column,
    required this.rule,
  });

  /// Whether this issue is auto-fixable via `dart fix --apply`.
  bool get isDartFixable {
    const fixableRules = {
      'prefer_const_constructors',
      'prefer_const_literals_to_create_immutables',
      'prefer_final_locals',
      'unnecessary_new',
      'use_key_in_widget_constructors',
      'avoid_print',
      'use_full_hex_values_for_flutter_colors',
    };
    return fixableRules.contains(rule);
  }

  /// Whether the issue looks like a spelling/dictionary issue.
  bool get isSpellingIssue {
    return category == IssueCategory.spelling ||
        message.toLowerCase().contains('unknown word') ||
        message.toLowerCase().contains('cspell') ||
        rule.contains('spell');
  }

  /// Extract the suspected unknown word from the message (if spelling issue).
  String? get unknownWord {
    if (!isSpellingIssue) return null;
    final match = RegExp('"([^"]+)"').firstMatch(message);
    return match?.group(1);
  }

  @override
  String toString() =>
      '${severity.name.toUpperCase()} • $message • $filePath:$line:$column • $rule';
}

/// Parses the text output of `flutter analyze` into structured [AnalysisIssue]s.
class AnalyzerParser {
  /// Line pattern: `   info • message • file:line:col • rule`
  static final _linePattern = RegExp(
    r'^\s*(error|warning|info)\s+[•·]\s+(.+?)\s+[•·]\s+(.+?):(\d+):(\d+)\s+[•·]\s+(\S+)\s*$',
    caseSensitive: false,
  );

  // ── Run + Parse ────────────────────────────────────────────

  /// Run `flutter analyze` in [projectPath] and return parsed issues.
  /// Returns empty list if analyze exits cleanly.
  Future<List<AnalysisIssue>> runAndParse(String projectPath) async {
    Logger.info('AnalyzerParser: running flutter analyze in $projectPath');
    final result = await Process.run(
      'flutter',
      ['analyze', '--no-pub'],
      workingDirectory: projectPath,
      runInShell: true,
    );

    final raw = '${result.stdout}\n${result.stderr}';
    Logger.debug(
      'AnalyzerParser: exit=${result.exitCode}, output length=${raw.length}',
    );
    return parseOutput(raw);
  }

  /// Parse raw text output into a list of issues.
  List<AnalysisIssue> parseOutput(String output) {
    final issues = <AnalysisIssue>[];
    for (final line in output.split('\n')) {
      final issue = _parseLine(line.trim());
      if (issue != null) issues.add(issue);
    }
    Logger.info('AnalyzerParser: parsed ${issues.length} issue(s)');
    return issues;
  }

  // ── Filtering helpers ──────────────────────────────────────

  List<AnalysisIssue> errorsOnly(List<AnalysisIssue> issues) =>
      issues.where((i) => i.severity == IssueSeverity.error).toList();

  List<AnalysisIssue> fixableIssues(List<AnalysisIssue> issues) =>
      issues.where((i) => i.isDartFixable).toList();

  List<AnalysisIssue> spellingIssues(List<AnalysisIssue> issues) =>
      issues.where((i) => i.isSpellingIssue).toList();

  List<AnalysisIssue> unusedCodeIssues(List<AnalysisIssue> issues) =>
      issues.where((i) => i.category == IssueCategory.unusedCode).toList();

  // ── Private ────────────────────────────────────────────────

  AnalysisIssue? _parseLine(String line) {
    final match = _linePattern.firstMatch(line);
    if (match == null) return null;

    final severity = _parseSeverity(match.group(1)!);
    final message = match.group(2)!.trim();
    final filePath = match.group(3)!.trim();
    final lineNum = int.tryParse(match.group(4)!) ?? 0;
    final colNum = int.tryParse(match.group(5)!) ?? 0;
    final rule = match.group(6)!.trim();

    return AnalysisIssue(
      severity: severity,
      category: _classifyRule(rule, message),
      message: message,
      filePath: filePath,
      line: lineNum,
      column: colNum,
      rule: rule,
    );
  }

  IssueSeverity _parseSeverity(String raw) {
    switch (raw.toLowerCase()) {
      case 'error':
        return IssueSeverity.error;
      case 'warning':
        return IssueSeverity.warning;
      default:
        return IssueSeverity.info;
    }
  }

  IssueCategory _classifyRule(String rule, String message) {
    if (rule.contains('spell') || message.contains('unknown word')) {
      return IssueCategory.spelling;
    }
    if (rule.startsWith('unused_')) {
      return IssueCategory.unusedCode;
    }
    if (rule.contains('import') || message.contains('import')) {
      return IssueCategory.importMissing;
    }
    if (rule.contains('deprecated') || message.contains('deprecated')) {
      return IssueCategory.deprecation;
    }
    if (rule.contains('type') || message.contains('null')) {
      return IssueCategory.typeError;
    }
    if (rule.startsWith('prefer_') ||
        rule.startsWith('use_') ||
        rule.startsWith('avoid_')) {
      return IssueCategory.lint;
    }
    return IssueCategory.other;
  }
}

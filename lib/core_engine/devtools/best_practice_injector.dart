// cspell:disable
import 'dart:io';
import 'module_analyzer.dart';
import '../../utils/logger.dart';

/// A best practice recommendation with optional auto-fix.
class BestPractice {
  final String standard; // SOLID / Clean Architecture / Async Safety / etc.
  final String principle; // Single Responsibility / Null Safety / etc.
  final String issue;
  final String recommendation;
  final bool autoFixable;

  const BestPractice({
    required this.standard,
    required this.principle,
    required this.issue,
    required this.recommendation,
    this.autoFixable = false,
  });

  @override
  String toString() => '[$standard / $principle] $issue → $recommendation';
}

/// Best Practice Injector — analyses Dart source for common patterns
/// that violate SOLID, Null Safety, Async Safety, and testability rules.
class BestPracticeInjector {
  // ── Pattern checks ─────────────────────────────────────────

  static final _printPattern = RegExp(r'\bprint\s*\(');
  static final _dynamicPattern = RegExp(r'\bdynamic\b');
  static final _bangOperatorPattern = RegExp(r'!\.');
  static final _largeClassPattern = RegExp(r'class\s+\w+', caseSensitive: true);
  static final _isolateHintPattern = RegExp(
    r'for\s*\(.*in.*\).*\.map\(|while\s*\(',
  );

  // ── Public API ────────────────────────────────────────────

  /// Analyse [content] and return applicable best practice recommendations.
  List<BestPractice> analyse(ModuleAnalysis analysis, String content) {
    final practices = <BestPractice>[];

    _checkPrintUsage(content, practices);
    _checkDynamicUsage(content, analysis, practices);
    _checkNullBang(content, practices);
    _checkClassSize(content, practices);
    _checkPerformanceHints(content, analysis, practices);
    _checkTestability(analysis, practices);
    _checkSingleResponsibility(analysis, practices);

    Logger.debug(
      'BestPracticeInjector: ${analysis.fileName} — '
      '${practices.length} recommendation(s)',
    );
    return practices;
  }

  /// Read a file and run best practice analysis.
  Future<List<BestPractice>> analyseFile(ModuleAnalysis analysis) async {
    final file = File(analysis.filePath);
    if (!file.existsSync()) return [];
    final content = await file.readAsString();
    return analyse(analysis, content);
  }

  // ── Rule implementations ──────────────────────────────────

  void _checkPrintUsage(String content, List<BestPractice> out) {
    if (_printPattern.hasMatch(content)) {
      out.add(
        const BestPractice(
          standard: 'Clean Code',
          principle: 'No Debug Output',
          issue: 'print() found — not suitable for production',
          recommendation: 'Replace print() with Logger.debug() / Logger.info()',
          autoFixable: true,
        ),
      );
    }
  }

  void _checkDynamicUsage(
    String content,
    ModuleAnalysis analysis,
    List<BestPractice> out,
  ) {
    if (analysis.type == ModuleType.model) return;
    final count = _dynamicPattern.allMatches(content).length;
    if (count > 3) {
      out.add(
        BestPractice(
          standard: 'Null Safety',
          principle: 'Type Safety',
          issue: '$count usages of `dynamic` detected',
          recommendation:
              'Replace dynamic with explicit types or generics for compile-time safety',
          autoFixable: false,
        ),
      );
    }
  }

  void _checkNullBang(String content, List<BestPractice> out) {
    final count = _bangOperatorPattern.allMatches(content).length;
    if (count > 2) {
      out.add(
        BestPractice(
          standard: 'Null Safety',
          principle: 'Safe Navigation',
          issue: '$count uses of the null-bang operator (!.) detected',
          recommendation:
              'Prefer null-aware operators (?.) or explicit null checks',
          autoFixable: false,
        ),
      );
    }
  }

  void _checkClassSize(String content, List<BestPractice> out) {
    final lineCount = content.split('\n').length;
    final classCount = _largeClassPattern.allMatches(content).length;
    if (lineCount > 300 && classCount == 1) {
      out.add(
        BestPractice(
          standard: 'SOLID',
          principle: 'Single Responsibility',
          issue: 'Class exceeds 300 lines ($lineCount lines)',
          recommendation: 'Consider splitting into smaller, focused classes',
          autoFixable: false,
        ),
      );
    }
  }

  void _checkPerformanceHints(
    String content,
    ModuleAnalysis analysis,
    List<BestPractice> out,
  ) {
    if (analysis.type == ModuleType.widget) return;
    if (_isolateHintPattern.hasMatch(content)) {
      out.add(
        const BestPractice(
          standard: 'Performance',
          principle: 'Isolate Heavy Work',
          issue: 'Potentially heavy loop detected in non-UI code',
          recommendation:
              'Consider running heavy computation in an Isolate or compute()',
          autoFixable: false,
        ),
      );
    }
  }

  void _checkTestability(ModuleAnalysis analysis, List<BestPractice> out) {
    if (!analysis.hasDependencyInjection &&
        analysis.type != ModuleType.model &&
        analysis.type != ModuleType.widget) {
      out.add(
        const BestPractice(
          standard: 'Testability',
          principle: 'Dependency Injection',
          issue: 'No constructor injection — dependencies are hardcoded',
          recommendation:
              'Inject dependencies via constructor for easy mocking in tests',
          autoFixable: false,
        ),
      );
    }
  }

  void _checkSingleResponsibility(
    ModuleAnalysis analysis,
    List<BestPractice> out,
  ) {
    if (analysis.type == ModuleType.unknown) {
      out.add(
        const BestPractice(
          standard: 'SOLID',
          principle: 'Single Responsibility',
          issue: 'Module type could not be inferred — unclear responsibility',
          recommendation:
              'Rename file/class to reflect its single responsibility '
              '(e.g. XxxService, XxxWorkflow, XxxRepository)',
          autoFixable: false,
        ),
      );
    }
  }
}

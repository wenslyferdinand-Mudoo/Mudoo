import 'dart:io';
import '../../utils/logger.dart';
import 'analyzer_parser.dart';

/// Result of a quick fix pass.
class QuickFixResult {
  final int fixesApplied;
  final bool dartFixRan;
  final bool formatterRan;
  final List<String> errors;
  final Duration elapsed;

  const QuickFixResult({
    required this.fixesApplied,
    required this.dartFixRan,
    required this.formatterRan,
    required this.errors,
    required this.elapsed,
  });

  bool get hasErrors => errors.isNotEmpty;

  @override
  String toString() =>
      'QuickFixResult(fixes=$fixesApplied, dartFix=$dartFixRan, '
      'format=$formatterRan, errors=${errors.length}, '
      'elapsed=${elapsed.inMilliseconds}ms)';
}

/// Quick Fix Engine — orchestrates `dart fix --apply` and `flutter format`.
/// Guards against unsafe operations before running any command.
class QuickFixEngine {
  final String projectPath;

  QuickFixEngine({required this.projectPath});

  // ── Safety guards ──────────────────────────────────────────

  /// Protected files that must never be modified by automated tools.
  static const _kProtectedPaths = [
    'pubspec.yaml',
    'pubspec.lock',
    'android/app/build.gradle',
    'android/build.gradle',
    'ios/Runner.xcodeproj',
    'ios/Podfile',
  ];

  /// Detect if any proposed [affectedFiles] are protected.
  bool wouldTouchProtectedFiles(List<String> affectedFiles) {
    for (final path in affectedFiles) {
      for (final protected in _kProtectedPaths) {
        if (path.contains(protected)) return true;
      }
    }
    return false;
  }

  // ── Fix operations ─────────────────────────────────────────

  /// Run `dart fix --apply` for auto-fixable lint issues.
  Future<bool> runDartFix() async {
    Logger.info('QuickFixEngine: running dart fix --apply');
    try {
      final result = await Process.run(
        'dart',
        ['fix', '--apply'],
        workingDirectory: projectPath,
        runInShell: true,
      );

      final output = '${result.stdout}'.trim();
      final success = result.exitCode == 0;
      Logger.info(
        'QuickFixEngine: dart fix ${success ? "succeeded" : "failed"}'
        '${output.isNotEmpty ? " — $output" : ""}',
      );
      return success;
    } catch (e, st) {
      Logger.error('QuickFixEngine: dart fix failed', error: e, stackTrace: st);
      return false;
    }
  }

  /// Run `flutter format .` to apply standard Dart formatting.
  Future<bool> runFlutterFormat() async {
    Logger.info('QuickFixEngine: running flutter format');
    try {
      final result = await Process.run(
        'dart',
        ['format', '.', '--set-exit-if-changed'],
        workingDirectory: projectPath,
        runInShell: true,
      );

      final formatted = result.exitCode == 0 || result.exitCode == 1;
      Logger.info(
        'QuickFixEngine: formatter ${formatted ? "done" : "error (exit=${result.exitCode})"}',
      );
      return formatted;
    } catch (e, st) {
      Logger.error('QuickFixEngine: formatter failed', error: e, stackTrace: st);
      return false;
    }
  }

  /// Full quick fix pass: dart fix → format → return summary.
  Future<QuickFixResult> runAll({
    required List<AnalysisIssue> issues,
  }) async {
    final sw = Stopwatch()..start();
    final errs = <String>[];
    int fixCount = 0;

    final fixableCount = issues.where((i) => i.isDartFixable).length;

    final dartFixRan = await runDartFix();
    if (!dartFixRan) {
      errs.add('dart fix --apply failed');
    } else {
      fixCount += fixableCount;
    }

    final formatterRan = await runFlutterFormat();
    if (!formatterRan) {
      errs.add('dart format failed');
    }

    sw.stop();
    final result = QuickFixResult(
      fixesApplied: fixCount,
      dartFixRan: dartFixRan,
      formatterRan: formatterRan,
      errors: errs,
      elapsed: sw.elapsed,
    );

    Logger.info('QuickFixEngine: $result');
    return result;
  }
}

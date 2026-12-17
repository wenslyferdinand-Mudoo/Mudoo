import 'dart:io';
import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../devtools/analyzer_parser.dart';
import '../devtools/quickfix_engine.dart';
import '../../utils/logger.dart';

/// Quick Fix Workflow — targeted automatic code fix pass.
/// Runs `dart fix --apply` + `dart format` on demand or after analysis.
///
/// DEVELOPMENT-MODE ONLY.
/// Priority: MEDIUM | Type: BACKGROUND
class QuickFixWorkflow extends Workflow {
  final String projectPath;
  late final AnalyzerParser _parser;
  late final QuickFixEngine _fixEngine;

  QuickFixWorkflow({String? projectPath})
      : projectPath = projectPath ?? Directory.current.path {
    _parser = AnalyzerParser();
    _fixEngine = QuickFixEngine(projectPath: this.projectPath);
  }

  @override
  String get name => 'QuickFixWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.medium;

  @override
  WorkflowType get type => WorkflowType.background;

  @override
  int get maxRetries => 1;

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    switch (event.type) {
      case EventTypes.quickFixRequested:
        await _runQuickFix(event);
        break;
    }
  }

  Future<void> _runQuickFix(MudooEvent event) async {
    final analyzeFirst = event.payload?['analyzeFirst'] as bool? ?? true;

    List<AnalysisIssue> issues = [];
    if (analyzeFirst) {
      issues = await _parser.runAndParse(projectPath);
      Logger.info('QuickFixWorkflow: ${issues.length} issue(s) before fix');
    }

    final result = await _fixEngine.runAll(issues: issues);

    Logger.info(
      'QuickFixWorkflow: ${result.fixesApplied} fix(es) applied '
      '(${result.elapsed.inMilliseconds}ms)'
      '${result.hasErrors ? " — ERRORS: ${result.errors}" : ""}',
    );
  }
}

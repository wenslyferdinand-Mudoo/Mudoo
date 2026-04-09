import 'dart:io';
import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../devtools/analyzer_parser.dart';
import '../devtools/quickfix_engine.dart';
import '../devtools/dictionary_manager.dart';
import '../devtools/report_builder.dart';
import '../../utils/logger.dart';

/// Dev Pipeline Workflow — full engineering automation:
/// analyze → classify → dart fix → format → learn words → generate report.
///
/// DEVELOPMENT-MODE ONLY — runs at dev time, not in production.
/// Priority: LOW | Type: BACKGROUND
class DevPipelineWorkflow extends Workflow {
  final String projectPath;
  late final AnalyzerParser _parser;
  late final QuickFixEngine _fixEngine;
  late final DictionaryManager _dictManager;
  late final ReportBuilder _reportBuilder;

  DevPipelineWorkflow({String? projectPath})
      : projectPath = projectPath ?? Directory.current.path {
    _parser = AnalyzerParser();
    _fixEngine = QuickFixEngine(projectPath: this.projectPath);
    _dictManager = DictionaryManager(projectPath: this.projectPath);
    _reportBuilder = ReportBuilder(projectPath: this.projectPath);
  }

  @override
  String get name => 'DevPipelineWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.low;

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
      case EventTypes.devPipelineRequested:
        await _runFullPipeline();
        break;
      case EventTypes.devAnalysisRequested:
        await _runAnalysisOnly();
        break;
    }
  }

  // ── Pipeline steps ─────────────────────────────────────────

  Future<void> _runFullPipeline() async {
    Logger.info('DevPipelineWorkflow: ── PIPELINE START ──');
    final sw = Stopwatch()..start();

    // STEP 1 — Analyze
    final issuesBefore = await _parser.runAndParse(projectPath);
    Logger.info('DevPipelineWorkflow: ${issuesBefore.length} issue(s) found');

    // STEP 2 — Learn spelling issues
    final spellingIssues = _parser.spellingIssues(issuesBefore);
    final unknownWords = spellingIssues
        .map((i) => i.unknownWord)
        .whereType<String>()
        .toList();
    final wordsLearned = await _dictManager.learnWords(unknownWords);

    // STEP 3 — Quick fix
    final fixResult = await _fixEngine.runAll(issues: issuesBefore);

    // STEP 4 — Re-analyze after fixes
    final issuesAfter = await _parser.runAndParse(projectPath);
    final resolved = issuesBefore.length - issuesAfter.length;

    sw.stop();

    // STEP 5 — Report
    await _reportBuilder.buildDevReport(
      issuesBefore: issuesBefore,
      issuesAfter: issuesAfter,
      quickFixesApplied: fixResult.fixesApplied,
      wordsLearned: wordsLearned,
    );

    Logger.info(
      'DevPipelineWorkflow: ── PIPELINE DONE ── '
      '(${sw.elapsedMilliseconds}ms | resolved=$resolved | '
      'fixes=${fixResult.fixesApplied} | words=$wordsLearned)',
    );
  }

  Future<void> _runAnalysisOnly() async {
    final issues = await _parser.runAndParse(projectPath);
    Logger.info(
      'DevPipelineWorkflow: analysis-only — '
      '${issues.length} issue(s) '
      '(${_parser.errorsOnly(issues).length} errors)',
    );
  }
}

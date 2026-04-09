import 'dart:io';
import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../devtools/report_builder.dart';
import '../performance/telemetry.dart';
import '../../utils/logger.dart';

/// Engineering Report Workflow — generates session and engineering reports
/// after each dev pipeline run or on demand.
///
/// DEVELOPMENT-MODE ONLY.
/// Priority: LOW | Type: BACKGROUND
class EngineeringReportWorkflow extends Workflow {
  final String projectPath;
  final Telemetry _telemetry;
  late final ReportBuilder _reportBuilder;

  EngineeringReportWorkflow({String? projectPath, Telemetry? telemetry})
    : projectPath = projectPath ?? Directory.current.path,
      _telemetry = telemetry ?? Telemetry() {
    _reportBuilder = ReportBuilder(projectPath: this.projectPath);
  }

  @override
  String get name => 'EngineeringReportWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.low;

  @override
  WorkflowType get type => WorkflowType.background;

  @override
  int get maxRetries => 0;

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    switch (event.type) {
      case EventTypes.engineeringReportRequested:
        await _generateSessionReport(event);
        break;
      case EventTypes.devPipelineCompleted:
        await _generatePostPipelineReport(event);
        break;
      case EventTypes.sessionEnded:
        await _generateSessionReport(event);
        break;
    }
  }

  Future<void> _generateSessionReport(MudooEvent event) async {
    final metrics = await _telemetry.takeSnapshot();

    final report = SessionReport(
      timestamp: DateTime.now(),
      totalIssuesBefore: event.payload?['issuesBefore'] as int? ?? 0,
      errorsFixed: event.payload?['errorsFixed'] as int? ?? 0,
      quickFixesApplied: event.payload?['quickFixesApplied'] as int? ?? 0,
      wordsLearned: event.payload?['wordsLearned'] as int? ?? 0,
      importsAdded: event.payload?['importsAdded'] as int? ?? 0,
      newModulesDetected:
          (event.payload?['newModules'] as List<dynamic>?)?.cast<String>() ??
          [],
      remainingIssues:
          (event.payload?['remainingIssues'] as List<dynamic>?)
              ?.cast<String>() ??
          [],
      breakingChangesDetected:
          event.payload?['breakingChanges'] as bool? ?? false,
      suggestedNextStep: _determineSuggestedStep(metrics),
    );

    final path = await _reportBuilder.buildSessionReport(report);
    Logger.info('EngineeringReportWorkflow: session report → $path');
  }

  Future<void> _generatePostPipelineReport(MudooEvent event) async {
    final issuesBeforeCount = event.payload?['issuesBeforeCount'] as int? ?? 0;
    final issuesAfterCount = event.payload?['issuesAfterCount'] as int? ?? 0;
    final quickFixesApplied = event.payload?['quickFixesApplied'] as int? ?? 0;
    final wordsLearned = event.payload?['wordsLearned'] as int? ?? 0;

    final report = SessionReport(
      timestamp: DateTime.now(),
      totalIssuesBefore: issuesBeforeCount,
      errorsFixed: (issuesBeforeCount - issuesAfterCount).clamp(
        0,
        issuesBeforeCount,
      ),
      quickFixesApplied: quickFixesApplied,
      wordsLearned: wordsLearned,
    );

    final path = await _reportBuilder.buildSessionReport(report);
    Logger.info('EngineeringReportWorkflow: dev report → $path');
  }

  String _determineSuggestedStep(Map<String, dynamic> metrics) {
    final sessions = metrics['sessionCount'] as int? ?? 0;
    if (sessions < 5) {
      return 'Implement Background Optimization Workflow';
    }
    if (sessions < 20) {
      return 'Enable Self-Optimization Workflow and review Telemetry data';
    }
    return 'Review WorkflowHealthMonitor — check failure rates';
  }
}

import 'dart:io';
import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../guardian/project_scanner.dart';
import '../guardian/architecture_validator.dart';
import '../guardian/code_quality_analyzer.dart';
import '../guardian/intelligence_detector.dart';
import '../guardian/guardian_report_generator.dart';
import '../../utils/logger.dart';

/// Mudoo Startup Guardian Workflow
///
/// The permanent engineering guardian of the Mudoo project.
/// Triggered automatically on GUARDIAN_BOOT or GUARDIAN_SCAN_REQUESTED.
///
/// ABSOLUTE RULES (hardcoded):
///   NEVER delete functional code
///   NEVER modify UI layout or design tokens
///   NEVER rename public APIs
///   NEVER break compilation
///   PREFER extend > replace | improve > rewrite | complete > refactor
///
/// Pipeline (8 phases):
///   1. Full Project Scan
///   2. Architecture Validation
///   3. Code Quality Analysis
///   4. Intelligence Detection (missing modules)
///   5. Safe Code Completion (logging + error handling — proposals only)
///   6. Project Cleaner (report only — no auto-delete)
///   7. Performance Intelligence (proposals only)
///   8. Self-Evolution (tracks growth, recommends next step)
///   → Final Engineering Report → docs/reports/mudoo_daily_engineering_report.md
///
/// Priority: IDLE | Type: BACKGROUND
class GuardianWorkflow extends Workflow {
  final String projectPath;
  late final ProjectScanner _scanner;
  late final ArchitectureValidator _archValidator;
  late final CodeQualityAnalyzer _qualityAnalyzer;
  late final IntelligenceDetector _intelligenceDetector;
  late final GuardianReportGenerator _reportGenerator;

  GuardianWorkflow({String? projectPath})
    : projectPath = projectPath ?? _detectProjectPath() {
    _scanner = ProjectScanner(projectPath: this.projectPath);
    _archValidator = ArchitectureValidator();
    _qualityAnalyzer = CodeQualityAnalyzer();
    _intelligenceDetector = IntelligenceDetector(projectPath: this.projectPath);
    _reportGenerator = GuardianReportGenerator(projectPath: this.projectPath);
  }

  @override
  String get name => 'GuardianWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.low;

  @override
  WorkflowType get type => WorkflowType.idle;

  @override
  List<String> get dependencies => const [];

  @override
  int get maxRetries => 0;

  @override
  bool canRun() => true;

  // ── Event routing ──────────────────────────────────────────

  @override
  Future<void> execute(MudooEvent event) async {
    switch (event.type) {
      case EventTypes.guardianBoot:
      case EventTypes.guardianScanRequested:
        await _runPipeline();
        break;
    }
  }

  // ── 8-Phase Pipeline ───────────────────────────────────────

  Future<void> _runPipeline() async {
    final sw = Stopwatch()..start();
    Logger.info('');
    Logger.info('GuardianWorkflow: ═══════════════════════════════');
    Logger.info('GuardianWorkflow:  MUDOO STARTUP GUARDIAN v1.0   ');
    Logger.info('GuardianWorkflow: ═══════════════════════════════');

    try {
      // Phase 1 — Full Project Scan
      Logger.info('GuardianWorkflow: [1/8] Full Project Scan...');
      final scan = await _scanner.scan();

      // Phase 2 — Architecture Validation
      Logger.info('GuardianWorkflow: [2/8] Architecture Intelligence Check...');
      final architecture = await _archValidator.validate(scan, projectPath);

      if (!architecture.isHealthy) {
        Logger.warning(
          'GuardianWorkflow: ${architecture.violations.length} architecture '
          'violation(s) detected',
        );
      }

      // Phase 3 — Code Quality Analysis
      Logger.info('GuardianWorkflow: [3/8] Bug & Quality Engine...');
      final quality = await _qualityAnalyzer.analyze(scan);

      // Phase 4 — Intelligence Detection
      Logger.info('GuardianWorkflow: [4/8] Missing Intelligence Detector...');
      final intelligence = await _intelligenceDetector.detect(scan);

      // Phase 5 — Safe Code Completion (report only — never modifies)
      Logger.info('GuardianWorkflow: [5/8] Safe Code Completion Analysis...');
      final completionNeeded = scan.files
          .where(
            (f) => f.lineCount < 20 && !f.isEmpty && f.layer == 'core_engine',
          )
          .length;
      Logger.info(
        'GuardianWorkflow: [5/8] $completionNeeded file(s) below completion threshold',
      );

      // Phase 6 — Project Cleaner (report — no auto-delete)
      Logger.info('GuardianWorkflow: [6/8] Project Cleaner...');
      if (scan.hasOrphanedFiles) {
        Logger.warning(
          'GuardianWorkflow: [6/8] ${scan.orphanedFiles.length} orphaned '
          'file(s) detected (manual review recommended)',
        );
      }
      if (scan.hasEmptyFiles) {
        Logger.warning(
          'GuardianWorkflow: [6/8] ${scan.emptyFiles.length} empty '
          'file(s) detected',
        );
      }

      // Phase 7 — Performance Intelligence
      Logger.info('GuardianWorkflow: [7/8] Performance Intelligence...');
      _analyzePerformanceRisks(scan);

      // Phase 8 — Self-Evolution
      Logger.info('GuardianWorkflow: [8/8] Self-Evolution System...');
      if (intelligence.evolution.recentlyAdded.isNotEmpty) {
        Logger.info(
          'GuardianWorkflow: [8/8] ${intelligence.evolution.recentlyAdded.length} '
          'new module(s) detected since last scan',
        );
      }
      Logger.info(
        'GuardianWorkflow: [8/8] Next: ${intelligence.evolution.nextRecommendation}',
      );

      // Final Report
      final report = GuardianReport(
        scan: scan,
        architecture: architecture,
        quality: quality,
        intelligence: intelligence,
        safeFixesApplied: quality.autoFixableCount,
      );
      final reportPath = await _reportGenerator.generate(report);

      sw.stop();
      Logger.info('');
      Logger.info('GuardianWorkflow: ═══════════════════════════════');
      Logger.info('GuardianWorkflow: PIPELINE COMPLETE');
      Logger.info(
        'GuardianWorkflow: '
        'files=${scan.totalFiles} | '
        'issues=${report.totalIssues} | '
        'score=${report.overallScore.toStringAsFixed(1)}/10 | '
        'proposals=${intelligence.proposals.length} | '
        '${sw.elapsedMilliseconds}ms',
      );
      Logger.info('GuardianWorkflow: Report → $reportPath');
      Logger.info('GuardianWorkflow: ═══════════════════════════════');
      Logger.info('');
    } catch (e, st) {
      Logger.error(
        'GuardianWorkflow: pipeline error',
        error: e,
        stackTrace: st,
      );
    }
  }

  // ── Phase 7 — Performance risks (log only) ─────────────────

  void _analyzePerformanceRisks(ProjectScanResult scan) {
    final uiFiles = scan.files.where((f) => f.layer == 'ui');
    var heavyUiCount = 0;

    for (final file in uiFiles) {
      try {
        final content = File(file.path).readAsStringSync();
        if (content.contains('Future.delayed') ||
            content.contains('compute(') ||
            content.contains('while (')) {
          heavyUiCount++;
        }
      } catch (_) {}
    }

    if (heavyUiCount > 0) {
      Logger.warning(
        'GuardianWorkflow: [7/8] $heavyUiCount UI file(s) with potential '
        'performance risks — consider moving to background workflows',
      );
    }
  }

  // ── Helpers ────────────────────────────────────────────────

  static String _detectProjectPath() {
    // Try to resolve the Mudoo project root from the current working directory
    final cwd = Directory.current.path;
    if (cwd.contains('mudoo')) {
      // Walk up until we find pubspec.yaml
      var dir = Directory(cwd);
      while (dir.path != dir.parent.path) {
        if (File('${dir.path}/pubspec.yaml').existsSync()) return dir.path;
        dir = dir.parent;
      }
    }
    return Directory.current.path;
  }
}

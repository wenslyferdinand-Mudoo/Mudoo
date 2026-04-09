import 'dart:io';
import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../devtools/module_analyzer.dart';
import '../devtools/architecture_enforcer.dart';
import '../devtools/code_enricher.dart';
import '../devtools/dependency_resolver.dart';
import '../devtools/best_practice_injector.dart';
import '../devtools/completion_report.dart';
import '../../utils/logger.dart';

/// Module Completion Workflow — Mudoo Autonomous Module Builder.
///
/// Triggered whenever a Dart file is created, modified, or added.
/// Pipeline: Analyze → Enforce → Enrich → Best Practices → Deps → Report.
///
/// SAFETY RULES (hardcoded):
///  - Never deletes existing logic
///  - Never modifies public API without explicit request
///  - Detects duplicates before any creation
///  - Skips generated files (*.g.dart, *.freezed.dart)
///
/// Priority: LOW | Type: BACKGROUND
class ModuleCompletionWorkflow extends Workflow {
  final String projectPath;
  late final ModuleAnalyzer _analyzer;
  late final ArchitectureEnforcer _enforcer;
  late final CodeEnricher _enricher;
  late final DependencyResolver _depResolver;
  late final BestPracticeInjector _bestPractice;
  late final CompletionReport _report;

  /// Files that must never be auto-modified.
  static const _kSkipPatterns = [
    '.g.dart',
    '.freezed.dart',
    '.mocks.dart',
    'generated',
    'build/',
  ];

  ModuleCompletionWorkflow({String? projectPath})
      : projectPath = projectPath ?? Directory.current.path {
    _analyzer = ModuleAnalyzer();
    _enforcer = ArchitectureEnforcer();
    _enricher = CodeEnricher();
    _depResolver = DependencyResolver(projectPath: this.projectPath);
    _bestPractice = BestPracticeInjector();
    _report = CompletionReport(projectPath: this.projectPath);
  }

  @override
  String get name => 'ModuleCompletionWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.low;

  @override
  WorkflowType get type => WorkflowType.background;

  @override
  List<String> get dependencies => const [];

  @override
  int get maxRetries => 1;

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    switch (event.type) {
      case EventTypes.fileCreated:
      case EventTypes.fileModified:
      case EventTypes.moduleAdded:
      case EventTypes.moduleCompletionRequested:
        await _runPipeline(event);
        break;
    }
  }

  // ── Pipeline ───────────────────────────────────────────────

  Future<void> _runPipeline(MudooEvent event) async {
    final filePath = event.payload?['filePath'] as String?;
    if (filePath == null) {
      Logger.warning('ModuleCompletionWorkflow: no filePath in payload');
      return;
    }

    // Safety: skip generated and non-Dart files
    if (_shouldSkip(filePath)) {
      Logger.debug('ModuleCompletionWorkflow: skipping $filePath (protected/generated)');
      return;
    }

    final sw = Stopwatch()..start();
    Logger.info('ModuleCompletionWorkflow: ── START $filePath ──');

    // STEP 1 — Analyze
    final analysis = await _analyzer.analyze(filePath);
    Logger.info(
      'ModuleCompletionWorkflow: [1/5] analyzed '
      '${analysis.fileName} (${analysis.type.name}, '
      'score=${(analysis.completenessScore * 100).toStringAsFixed(0)}%)',
    );

    // STEP 2 — Architecture enforcement
    final enforcement = _enforcer.enforce(analysis);
    Logger.info(
      'ModuleCompletionWorkflow: [2/5] enforcement — '
      '${enforcement.violations.length} violation(s)',
    );

    // STEP 3 — Code enrichment (append missing elements)
    final applyEnrichment = event.payload?['applyEnrichment'] as bool? ?? true;
    EnrichmentResult enrichment;
    if (applyEnrichment && analysis.missingElements.isNotEmpty) {
      final patches = _enricher.generatePatches(analysis);
      enrichment = await _enricher.applyPatches(
        filePath: filePath,
        patches: patches,
      );
      Logger.info(
        'ModuleCompletionWorkflow: [3/5] enriched — '
        '${enrichment.patchCount} patch(es) applied',
      );
    } else {
      enrichment = EnrichmentResult(
        filePath: filePath,
        appliedPatches: [],
        addedImports: [],
        fileModified: false,
      );
      Logger.info('ModuleCompletionWorkflow: [3/5] enrichment skipped');
    }

    // STEP 4 — Best practices
    final bestPractices = await _bestPractice.analyseFile(analysis);
    Logger.info(
      'ModuleCompletionWorkflow: [4/5] best practices — '
      '${bestPractices.length} recommendation(s)',
    );

    // STEP 5 — Dependency resolution
    final depProposals = await _depResolver.resolve(analysis);
    Logger.info(
      'ModuleCompletionWorkflow: [5/5] deps — '
      '${depProposals.length} proposal(s)',
    );

    // STEP 6 — Report
    final result = ModuleCompletionResult(
      analysis: analysis,
      enforcement: enforcement,
      enrichment: enrichment,
      bestPractices: bestPractices,
      dependencyProposals: depProposals,
    );
    final reportPath = await _report.write(result);

    sw.stop();
    Logger.info(
      'ModuleCompletionWorkflow: ── DONE ${analysis.fileName} ── '
      '(${sw.elapsedMilliseconds}ms | '
      'readiness=${analysis.readinessLabel} | '
      'compliance=${result.complianceLabel} | '
      'report=$reportPath)',
    );
  }

  // ── Safety guard ───────────────────────────────────────────

  bool _shouldSkip(String filePath) {
    final lower = filePath.toLowerCase();
    return _kSkipPatterns.any((p) => lower.contains(p));
  }
}

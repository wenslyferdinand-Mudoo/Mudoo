import 'dart:io';
import 'project_scanner.dart';
import '../../utils/logger.dart';

/// A single architecture violation finding.
class ArchitectureFinding {
  final String severity; // 'violation' | 'warning' | 'suggestion'
  final String category;
  final String file;
  final String description;
  final String recommendation;

  const ArchitectureFinding({
    required this.severity,
    required this.category,
    required this.file,
    required this.description,
    required this.recommendation,
  });

  bool get isViolation => severity == 'violation';

  @override
  String toString() => '[${severity.toUpperCase()}] $category — $description';
}

/// Architecture validation result for the entire project.
class ArchitectureValidationResult {
  final List<ArchitectureFinding> findings;
  final double architectureScore; // 0.0–10.0
  final DateTime validatedAt;

  ArchitectureValidationResult({
    required this.findings,
    required this.architectureScore,
  }) : validatedAt = DateTime.now();

  List<ArchitectureFinding> get violations =>
      findings.where((f) => f.isViolation).toList();

  List<ArchitectureFinding> get warnings =>
      findings.where((f) => f.severity == 'warning').toList();

  List<ArchitectureFinding> get suggestions =>
      findings.where((f) => f.severity == 'suggestion').toList();

  bool get isHealthy => violations.isEmpty;

  String get scoreLabel {
    if (architectureScore >= 9.0) return 'EXCELLENT';
    if (architectureScore >= 7.5) return 'GOOD';
    if (architectureScore >= 5.0) return 'FAIR';
    return 'CRITICAL';
  }
}

/// Phase 2 — Architecture Intelligence Validator.
/// Verifies the Mudoo layer contract:
///   Flutter UI → EventBridge → Orchestrator → Workflows → Storage
class ArchitectureValidator {
  // ── Expected architecture patterns ────────────────────────

  /// Files that MUST exist for a healthy Mudoo architecture.
  static const _requiredFiles = [
    'orchestrator/mudoo_orchestrator.dart',
    'events/event_bus.dart',
    'events/event_types.dart',
    'workflows/workflow.dart',
    'registry/workflow_registry.dart',
    'scheduler/workflow_scheduler.dart',
    'resources/resource_manager.dart',
    'storage/prefs_manager.dart',
  ];

  /// Patterns that indicate logic in the wrong layer.
  static final _uiBusinessLogicPattern = RegExp(
    r'SharedPreferences|sqlite|Future\.delayed|StreamController',
    caseSensitive: false,
  );
  static final _directServiceInUiPattern = RegExp(
    r'class\s+\w+\s+extends\s+(Stateful|Stateless)Widget',
    caseSensitive: true,
  );

  // ── Validation ─────────────────────────────────────────────

  Future<ArchitectureValidationResult> validate(
    ProjectScanResult scan,
    String projectPath,
  ) async {
    Logger.info(
      'ArchitectureValidator: validating ${scan.totalFiles} files...',
    );
    final findings = <ArchitectureFinding>[];

    _checkRequiredFiles(scan, projectPath, findings);
    _checkLayerSeparation(scan, findings);
    _checkOrphanedWorkflows(scan, findings);
    _checkEventBusUsage(scan, findings);

    final score = _computeScore(findings);

    Logger.info(
      'ArchitectureValidator: score=${score.toStringAsFixed(1)}/10 '
      '(${findings.where((f) => f.isViolation).length} violations, '
      '${findings.where((f) => f.severity == "warning").length} warnings)',
    );

    return ArchitectureValidationResult(
      findings: findings,
      architectureScore: score,
    );
  }

  // ── Rules ──────────────────────────────────────────────────

  void _checkRequiredFiles(
    ProjectScanResult scan,
    String projectPath,
    List<ArchitectureFinding> out,
  ) {
    final filePaths = scan.files.map((f) => f.relativePath).toList();
    for (final required in _requiredFiles) {
      final exists = filePaths.any((p) => p.contains(required));
      if (!exists) {
        out.add(
          ArchitectureFinding(
            severity: 'violation',
            category: 'MISSING_CORE_FILE',
            file: required,
            description: 'Required architecture file missing: $required',
            recommendation:
                'Create $required to complete the core architecture.',
          ),
        );
      }
    }
  }

  void _checkLayerSeparation(
    ProjectScanResult scan,
    List<ArchitectureFinding> out,
  ) {
    for (final file in scan.files) {
      if (file.layer != 'ui') continue;
      final content = _readFileSync(file.path);
      if (content == null) continue;

      if (_uiBusinessLogicPattern.hasMatch(content) &&
          _directServiceInUiPattern.hasMatch(content)) {
        out.add(
          ArchitectureFinding(
            severity: 'warning',
            category: 'BUSINESS_LOGIC_IN_UI',
            file: file.relativePath,
            description: 'Business logic (storage/streams) found in UI layer',
            recommendation:
                'Move data operations to a Workflow or Service. '
                'UI should communicate via EventBus only.',
          ),
        );
      }
    }
  }

  void _checkOrphanedWorkflows(
    ProjectScanResult scan,
    List<ArchitectureFinding> out,
  ) {
    final workflowFiles = scan.files.where(
      (f) =>
          f.relativePath.contains('workflow') &&
          f.relativePath.contains('core_engine'),
    );

    for (final wf in workflowFiles) {
      final isRegistered = scan.files.any(
        (f) =>
            f.relativePath.contains('registry') &&
            _readFileSync(f.path)?.contains(
                  wf.relativePath.split('/').last.replaceAll('.dart', ''),
                ) ==
                true,
      );

      if (!isRegistered &&
          !wf.relativePath.contains('workflow.dart') &&
          !wf.relativePath.contains('workflow_registry')) {
        out.add(
          ArchitectureFinding(
            severity: 'suggestion',
            category: 'UNREGISTERED_WORKFLOW',
            file: wf.relativePath,
            description:
                '${wf.relativePath.split('/').last} may not be registered in WorkflowRegistry',
            recommendation:
                'Register workflow in WorkflowRegistry for event routing.',
          ),
        );
      }
    }
  }

  void _checkEventBusUsage(
    ProjectScanResult scan,
    List<ArchitectureFinding> out,
  ) {
    final serviceFiles = scan.files.where((f) => f.layer == 'services');
    for (final service in serviceFiles) {
      final content = _readFileSync(service.path) ?? '';
      final importsEventBus =
          content.contains('EventBus') ||
          content.contains('event_bus') ||
          content.contains('MudooEvent');
      if (!importsEventBus && service.lineCount > 50) {
        out.add(
          ArchitectureFinding(
            severity: 'suggestion',
            category: 'MISSING_EVENT_BUS',
            file: service.relativePath,
            description:
                '${service.relativePath.split('/').last} does not use EventBus',
            recommendation:
                'Services should emit events via EventBus rather than direct callbacks.',
          ),
        );
      }
    }
  }

  // ── Helpers ───────────────────────────────────────────────

  double _computeScore(List<ArchitectureFinding> findings) {
    double penalty = 0.0;
    for (final f in findings) {
      if (f.isViolation) penalty += 1.0;
      if (f.severity == 'warning') penalty += 0.5;
      if (f.severity == 'suggestion') penalty += 0.1;
    }
    return (10.0 - penalty).clamp(0.0, 10.0);
  }

  String? _readFileSync(String path) {
    try {
      return File(path).readAsStringSync();
    } catch (_) {
      return null;
    }
  }
}

import '../models/constraint.dart';
import '../registry/specification_registry.dart';
import '../reports/spec_report_generator.dart';
import 'requirement_engine.dart';
import '../rules/privacy_rules.dart';
import '../rules/offline_rules.dart';
import '../rules/performance_rules.dart';
import '../../../utils/logger.dart';

/// Compliance Engine — evaluates the full specification at a point in time
/// and generates the official `mudoo_compliance.md` report.
///
/// Run periodically (e.g. at session end or dev pipeline trigger).
class ComplianceEngine {
  final SpecificationRegistry _registry;
  final RequirementEngine _reqEngine;
  final String projectPath;

  ComplianceEngine({
    SpecificationRegistry? registry,
    RequirementEngine? reqEngine,
    required this.projectPath,
  }) : _registry = registry ?? SpecificationRegistry.instance,
       _reqEngine = reqEngine ?? RequirementEngine();

  // ── Full compliance check ──────────────────────────────────

  /// Run a complete compliance evaluation and generate the report.
  Future<ComplianceSnapshot> runComplianceCheck({
    bool networkAvailable = true,
    bool audioPlaying = false,
    double batteryLevel = 1.0,
    double ramUsageMb = 0.0,
  }) async {
    Logger.info('ComplianceEngine: running compliance check');
    final spec = _registry.spec;

    // 1. Requirement compliance from tracked state
    final reqResults = _reqEngine.allStatuses.map((s) {
      return RequirementCompliance(
        requirement: s.requirement,
        compliant: s.compliant,
        note: s.lastViolationNote,
      );
    }).toList();

    // 2. Active rule violations from current context
    final ruleViolations = <RuleResult>[];

    final privacyRules = PrivacyRules(spec);
    ruleViolations.addAll(privacyRules.validateAll(spec.features));

    final offlineRules = OfflineRules(spec);
    if (!networkAvailable) {
      ruleViolations.addAll(
        offlineRules.validateAllFeatures(networkAvailable: false),
      );
    }

    final perfRules = PerformanceRules();
    ruleViolations.addAll(
      perfRules.validateAll(
        ramMb: ramUsageMb > 0 ? ramUsageMb : null,
        batteryLevel: batteryLevel < 1.0 ? batteryLevel : null,
        audioPlaying: audioPlaying ? true : null,
      ),
    );

    final snapshot = ComplianceSnapshot(
      spec: spec,
      results: reqResults,
      ruleViolations: ruleViolations,
    );

    Logger.info(
      'ComplianceEngine: score=${(snapshot.healthScore * 100).toStringAsFixed(0)}% '
      '(${snapshot.healthLabel}) | '
      'violations=${snapshot.violationCount} | '
      'ruleViolations=${ruleViolations.length}',
    );

    // 3. Write report
    final generator = SpecReportGenerator(projectPath: projectPath);
    await generator.generateComplianceReport(snapshot);

    return snapshot;
  }

  // ── Quick health check ────────────────────────────────────

  /// Return a fast health score without generating a full report.
  double quickHealthScore() {
    return _reqEngine.complianceRate;
  }

  /// Return whether the project is critically non-compliant.
  bool isCriticallyNonCompliant() {
    return _reqEngine.hasCriticalViolations;
  }
}

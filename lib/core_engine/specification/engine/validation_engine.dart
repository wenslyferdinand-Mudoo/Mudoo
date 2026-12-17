import '../models/constraint.dart';
import '../models/feature_spec.dart';
import 'specification_engine.dart';
import 'requirement_engine.dart';
import '../../../utils/logger.dart';

/// Validation result for a workflow pre-flight check.
class ValidationResult {
  final String workflowName;
  final bool approved;
  final List<RuleResult> violations;
  final String? blockReason;

  const ValidationResult({
    required this.workflowName,
    required this.approved,
    required this.violations,
    this.blockReason,
  });

  bool get hasWarnings => violations.any((v) => v.action == RuleAction.warn);
}

/// Validation Engine — pre-flight checker for workflows and features.
/// Combines spec evaluation + requirement tracking into a single gate.
///
/// Called by the OrchestratorBridge before each workflow dispatch.
class ValidationEngine {
  final SpecificationEngine _specEngine;
  final RequirementEngine _reqEngine;

  ValidationEngine({
    SpecificationEngine? specEngine,
    RequirementEngine? reqEngine,
  }) : _specEngine = specEngine ?? SpecificationEngine(),
       _reqEngine = reqEngine ?? RequirementEngine();

  // ── Workflow validation ────────────────────────────────────

  /// Pre-flight check for a named workflow.
  ValidationResult validateWorkflow({
    required String workflowName,
    required bool requiresNetwork,
    required bool networkAvailable,
    required double batteryLevel,
    required bool audioPlaying,
    double ramUsageMb = 0.0,
  }) {
    final eval = _specEngine.evaluate(
      SpecContext(
        workflowName: workflowName,
        workflowRequiresNetwork: requiresNetwork,
        networkAvailable: networkAvailable,
        batteryLevel: batteryLevel,
        audioPlaying: audioPlaying,
        ramUsageMb: ramUsageMb,
      ),
    );

    final result = ValidationResult(
      workflowName: workflowName,
      approved: eval.allowed,
      violations: eval.violations,
      blockReason: eval.isBlocked
          ? eval.violations
                .firstWhere((v) => v.action == RuleAction.block)
                .violation
          : null,
    );

    if (!result.approved) {
      Logger.warning(
        'ValidationEngine: "$workflowName" REJECTED — '
        '${result.blockReason ?? eval.worstAction.name}',
      );
    } else if (result.hasWarnings) {
      Logger.debug(
        'ValidationEngine: "$workflowName" approved with '
        '${result.violations.length} warning(s)',
      );
    }

    return result;
  }

  /// Validate a feature before activation.
  ValidationResult validateFeature(
    FeatureSpec feature, {
    required bool networkAvailable,
  }) {
    final eval = _specEngine.evaluate(
      SpecContext(
        featureName: feature.name,
        networkAvailable: networkAvailable,
      ),
    );

    return ValidationResult(
      workflowName: feature.name,
      approved: eval.allowed,
      violations: eval.violations,
      blockReason: eval.isBlocked
          ? eval.violations
                .firstWhere((v) => v.action == RuleAction.block)
                .violation
          : null,
    );
  }

  // ── Requirement tracking ──────────────────────────────────

  RequirementEngine get requirementEngine => _reqEngine;

  double get complianceRate => _reqEngine.complianceRate;

  bool get hasCriticalViolations => _reqEngine.hasCriticalViolations;
}

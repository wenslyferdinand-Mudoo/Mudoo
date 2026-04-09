import '../models/constraint.dart';
import '../rules/privacy_rules.dart';
import '../rules/offline_rules.dart';
import '../rules/performance_rules.dart';
import '../registry/specification_registry.dart';
import '../../../utils/logger.dart';

/// Context snapshot passed to the specification engine for evaluation.
class SpecContext {
  final bool networkAvailable;
  final bool audioPlaying;
  final double batteryLevel; // 0.0–1.0
  final double ramUsageMb;
  final String? featureName;
  final String? workflowName;
  final bool workflowRequiresNetwork;

  const SpecContext({
    this.networkAvailable = true,
    this.audioPlaying = false,
    this.batteryLevel = 1.0,
    this.ramUsageMb = 0.0,
    this.featureName,
    this.workflowName,
    this.workflowRequiresNetwork = false,
  });
}

/// Evaluation result from the specification engine.
class SpecEvaluation {
  final bool allowed;
  final List<RuleResult> violations;
  final RuleAction worstAction;

  SpecEvaluation({required this.violations})
    : allowed = !violations.any(
        (v) => v.action == RuleAction.block || v.action == RuleAction.suspend,
      ),
      worstAction = violations.isEmpty
          ? RuleAction.none
          : violations.fold(
              RuleAction.none,
              (prev, v) => v.action.index > prev.index ? v.action : prev,
            );

  bool get hasViolations => violations.isNotEmpty;
  bool get isBlocked => worstAction == RuleAction.block;
  bool get isSuspended => worstAction == RuleAction.suspend;
}

/// Specification Engine — the runtime gate between intent and execution.
/// Evaluates every workflow/feature dispatch against the active product spec.
///
/// Architecture flow:
///   EventBus → Orchestrator → SpecificationEngine.evaluate() → Workflow
class SpecificationEngine {
  final SpecificationRegistry _registry;
  late final PrivacyRules _privacy;
  late final OfflineRules _offline;
  late final PerformanceRules _performance;

  SpecificationEngine({SpecificationRegistry? registry})
    : _registry = registry ?? SpecificationRegistry.instance {
    final spec = _registry.spec;
    _privacy = PrivacyRules(spec);
    _offline = OfflineRules(spec);
    _performance = PerformanceRules();
  }

  // ── Core evaluation ────────────────────────────────────────

  /// Evaluate whether the given [context] is allowed to proceed.
  /// Returns [SpecEvaluation] — caller must check [SpecEvaluation.allowed].
  SpecEvaluation evaluate(SpecContext context) {
    final violations = <RuleResult>[];

    // 1. Feature privacy check
    if (context.featureName != null) {
      final feature = _registry.featureByName(context.featureName!);
      if (feature != null) {
        _add(violations, _privacy.validateFeature(feature));
        _add(
          violations,
          _offline.validateFeatureAvailability(
            feature,
            networkAvailable: context.networkAvailable,
          ),
        );
      }
    }

    // 2. Workflow offline check
    if (context.workflowName != null) {
      _add(
        violations,
        _offline.validateWorkflow(
          workflowName: context.workflowName!,
          requiresNetwork: context.workflowRequiresNetwork,
          networkAvailable: context.networkAvailable,
        ),
      );
    }

    // 3. Performance checks
    violations.addAll(
      _performance.validateAll(
        ramMb: context.ramUsageMb > 0 ? context.ramUsageMb : null,
        batteryLevel: context.batteryLevel < 1.0 ? context.batteryLevel : null,
        audioPlaying: context.audioPlaying ? true : null,
      ),
    );

    final evaluation = SpecEvaluation(violations: violations);

    if (evaluation.hasViolations) {
      Logger.warning(
        'SpecificationEngine: ${evaluation.violations.length} violation(s) '
        '— action=${evaluation.worstAction.name} '
        '(feature=${context.featureName}, '
        'workflow=${context.workflowName})',
      );
    }

    return evaluation;
  }

  // ── Convenience checks ─────────────────────────────────────

  /// Quick check: can this workflow run given current resource state?
  bool canWorkflowRun({
    required String workflowName,
    required bool requiresNetwork,
    required bool networkAvailable,
    required double batteryLevel,
    required bool audioPlaying,
  }) {
    final eval = evaluate(
      SpecContext(
        workflowName: workflowName,
        workflowRequiresNetwork: requiresNetwork,
        networkAvailable: networkAvailable,
        batteryLevel: batteryLevel,
        audioPlaying: audioPlaying,
      ),
    );
    return eval.allowed;
  }

  // ── Helpers ───────────────────────────────────────────────

  void _add(List<RuleResult> list, RuleResult result) {
    if (!result.passed) list.add(result);
  }
}

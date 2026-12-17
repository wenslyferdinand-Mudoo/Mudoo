import '../../orchestrator/mudoo_orchestrator.dart';
import '../../resources/resource_manager.dart';
import '../../scheduler/workflow_scheduler.dart';
import '../registry/specification_registry.dart';
import '../engine/validation_engine.dart';
import '../../../utils/logger.dart';

/// Specification Orchestrator Bridge — injects spec policy enforcement
/// directly into the Mudoo Orchestrator's execution flow.
///
/// Architecture:
///   User Action → EventBus → Orchestrator → [Bridge validates] → Workflow
///
/// The bridge reads live resource state from [ResourceManager] and evaluates
/// every workflow dispatch against the active [MudooSpecification].
class SpecificationOrchestratorBridge {
  final MudooOrchestrator orchestrator;
  final ResourceManager resourceManager;
  final WorkflowScheduler scheduler;
  final ValidationEngine _validation;
  final SpecificationRegistry _registry;

  bool _applied = false;

  SpecificationOrchestratorBridge({
    required this.orchestrator,
    required this.resourceManager,
    required this.scheduler,
    ValidationEngine? validationEngine,
    SpecificationRegistry? registry,
  }) : _validation = validationEngine ?? ValidationEngine(),
       _registry = registry ?? SpecificationRegistry.instance;

  // ── Apply spec policies ────────────────────────────────────

  /// Apply all specification-driven policies to the orchestrator.
  /// Call once after [SpecificationRegistry.initialize()].
  void applyRules() {
    if (_applied) {
      Logger.warning('SpecificationOrchestratorBridge: already applied');
      return;
    }

    final spec = _registry.spec;

    // Offline-first: disable network-heavy tasks if offline-first policy active
    if (spec.offlineFirst) {
      orchestrator.disableNetworkHeavyTasks();
      Logger.info(
        'SpecBridge: offline-first policy active — network-heavy tasks disabled',
      );
    }

    // Privacy-first: enable local processing mode
    if (spec.privacyFirst) {
      orchestrator.enableLocalProcessingMode();
      Logger.info(
        'SpecBridge: privacy-first policy active — local processing enforced',
      );
    }

    _applied = true;
    Logger.info('SpecificationOrchestratorBridge: spec policies applied ✓');
  }

  // ── Runtime resource-driven policy updates ─────────────────

  /// Re-evaluate resource-driven rules based on current device state.
  /// Call periodically or on resource change events.
  void evaluateResourcePolicies() {
    final battery = resourceManager.batteryLevel;
    final audio = resourceManager.isAudioPlaying;
    final ram = resourceManager.currentRamMb;

    // Battery rule: suspend low-priority workflows below 20%
    if (battery < 0.20) {
      scheduler.pauseLowPriority();
      Logger.warning(
        'SpecBridge: battery ${(battery * 100).toStringAsFixed(0)}% — '
        'low-priority workflows paused',
      );
    }

    // RAM rule: reduce background workflows above 200 MB
    if (ram > 200) {
      orchestrator.reduceBackgroundWorkflows();
      Logger.warning(
        'SpecBridge: RAM ${ram.toStringAsFixed(0)} MB — '
        'background workflows reduced',
      );
    }

    // Playback rule: block heavy analysis while audio plays
    if (audio) {
      orchestrator.blockHeavyAnalysis();
      Logger.info('SpecBridge: audio playing — heavy analysis blocked');
    }
  }

  // ── Pre-execution validation ──────────────────────────────

  /// Validate a workflow before it executes. Returns true if approved.
  bool validateWorkflowExecution({
    required String workflowName,
    bool requiresNetwork = false,
  }) {
    final result = _validation.validateWorkflow(
      workflowName: workflowName,
      requiresNetwork: requiresNetwork,
      networkAvailable: true, // [V3] Wire real connectivity check
      batteryLevel: resourceManager.batteryLevel,
      audioPlaying: resourceManager.isAudioPlaying,
      ramUsageMb: resourceManager.currentRamMb,
    );

    if (!result.approved) {
      Logger.warning(
        'SpecBridge: workflow "$workflowName" blocked — '
        '${result.blockReason}',
      );
    }

    return result.approved;
  }

  // ── Status ────────────────────────────────────────────────

  bool get isApplied => _applied;

  double get complianceRate => _validation.complianceRate;

  bool get hasCriticalViolations => _validation.hasCriticalViolations;
}

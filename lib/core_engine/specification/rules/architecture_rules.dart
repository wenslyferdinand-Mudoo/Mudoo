import '../models/constraint.dart';

/// Architecture Rules — validates structural decisions against Mudoo standards.
/// Covers: naming conventions, layer separation, module responsibilities.
class ArchitectureRules {
  // ── Rule: Workflow naming ─────────────────────────────────

  RuleResult validateWorkflowNaming(String className) {
    if (!className.endsWith('Workflow')) {
      return RuleResult.warn(
        'Architecture: "$className" should end with "Workflow".',
        fix: 'Rename to "${className}Workflow".',
      );
    }
    return const RuleResult.pass();
  }

  // ── Rule: Service naming ──────────────────────────────────

  RuleResult validateServiceNaming(String className) {
    if (!className.endsWith('Service') &&
        !className.endsWith('Manager') &&
        !className.endsWith('Engine')) {
      return RuleResult.warn(
        'Architecture: "$className" should end with Service/Manager/Engine.',
        fix: 'Rename to reflect responsibility.',
      );
    }
    return const RuleResult.pass();
  }

  // ── Rule: No UI in core engine ────────────────────────────

  RuleResult validateLayerSeparation({
    required String filePath,
    required bool hasFlutterWidgetImport,
  }) {
    final isInCoreEngine = filePath.contains('core_engine');
    if (isInCoreEngine && hasFlutterWidgetImport) {
      return const RuleResult.block(
        'Layer violation: Flutter widget imports found in core_engine layer.',
        fix:
            'Move UI logic to lib/ui/. Core engine must be Flutter-independent.',
      );
    }
    return const RuleResult.pass();
  }

  // ── Rule: Event-driven communication ─────────────────────

  RuleResult validateEventDriven({
    required bool usesDirectServiceCall,
    required String fromLayer,
    required String toLayer,
  }) {
    if (usesDirectServiceCall &&
        fromLayer == 'ui' &&
        toLayer == 'core_engine') {
      return const RuleResult.warn(
        'Architecture: UI layer should communicate via EventBus, '
        'not direct service calls.',
      );
    }
    return const RuleResult.pass();
  }

  // ── Rule: No singleton abuse ──────────────────────────────

  RuleResult validateSingletonUsage({
    required String className,
    required bool isSingleton,
    required bool hasTestableInterface,
  }) {
    if (isSingleton && !hasTestableInterface) {
      return RuleResult.warn(
        '"$className" is a singleton without a testable interface.',
        fix:
            'Extract an abstract interface for "$className" to enable mocking.',
      );
    }
    return const RuleResult.pass();
  }

  // ── Rule: Storage layer compliance ────────────────────────

  RuleResult validateStorageUsage({
    required String filePath,
    required bool usesSharedPrefsDirectly,
  }) {
    final isInCoreEngine = filePath.contains('core_engine');
    final isStorageLayer = filePath.contains('storage');

    if (isInCoreEngine && !isStorageLayer && usesSharedPrefsDirectly) {
      return const RuleResult.warn(
        'Architecture: Direct SharedPreferences use outside storage layer.',
        fix: 'Access SharedPreferences only via PrefsManager.',
      );
    }
    return const RuleResult.pass();
  }
}

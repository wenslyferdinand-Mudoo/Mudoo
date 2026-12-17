import 'module_analyzer.dart';
import '../../utils/logger.dart';

/// A single architecture violation.
class ArchitectureViolation {
  final String rule;
  final String description;
  final String suggestion;
  final bool isBlocking; // true = must fix before production

  const ArchitectureViolation({
    required this.rule,
    required this.description,
    required this.suggestion,
    this.isBlocking = false,
  });

  @override
  String toString() =>
      '[${isBlocking ? "BLOCKING" : "WARNING"}] $rule: $description';
}

/// Result of an architecture enforcement check.
class EnforcementResult {
  final String filePath;
  final List<ArchitectureViolation> violations;

  EnforcementResult({required this.filePath, required this.violations});

  bool get isCompliant => violations.isEmpty;

  List<ArchitectureViolation> get blockingViolations =>
      violations.where((v) => v.isBlocking).toList();
}

/// Architecture Enforcer — validates Mudoo structural rules against
/// a [ModuleAnalysis] result and returns actionable violations.
class ArchitectureEnforcer {
  // ── Core rules ─────────────────────────────────────────────

  /// Run all applicable Mudoo architecture rules on [analysis].
  EnforcementResult enforce(ModuleAnalysis analysis) {
    final violations = <ArchitectureViolation>[];

    _checkWorkflowRule(analysis, violations);
    _checkServiceRule(analysis, violations);
    _checkLoggingRule(analysis, violations);
    _checkErrorHandlingRule(analysis, violations);
    _checkDocumentationRule(analysis, violations);
    _checkNamingConventionRule(analysis, violations);

    final result = EnforcementResult(
      filePath: analysis.filePath,
      violations: violations,
    );

    if (violations.isEmpty) {
      Logger.info(
        'ArchitectureEnforcer: ${analysis.fileName} ✅ fully compliant',
      );
    } else {
      Logger.warning(
        'ArchitectureEnforcer: ${analysis.fileName} — '
        '${violations.length} violation(s) '
        '(${result.blockingViolations.length} blocking)',
      );
    }

    return result;
  }

  // ── Rule implementations ───────────────────────────────────

  void _checkWorkflowRule(ModuleAnalysis a, List<ArchitectureViolation> out) {
    if (a.type != ModuleType.workflow) return;
    if (!a.hasExtendsOrImplements) {
      out.add(
        const ArchitectureViolation(
          rule: 'WORKFLOW_EXTENDS',
          description: 'Workflow class must extend the Workflow abstract class',
          suggestion: 'Change: class XxxWorkflow extends Workflow { ... }',
          isBlocking: true,
        ),
      );
    }
  }

  void _checkServiceRule(ModuleAnalysis a, List<ArchitectureViolation> out) {
    if (a.type != ModuleType.service &&
        a.type != ModuleType.engine &&
        a.type != ModuleType.manager) {
      return;
    }
    if (!a.hasLifecycle) {
      out.add(
        ArchitectureViolation(
          rule: 'LIFECYCLE_REQUIRED',
          description:
              '${a.type.name} must implement initialize() and dispose()',
          suggestion:
              'Add: Future<void> initialize() async {} and Future<void> dispose() async {}',
          isBlocking: false,
        ),
      );
    }
    if (!a.hasDependencyInjection) {
      out.add(
        ArchitectureViolation(
          rule: 'DI_REQUIRED',
          description: '${a.type.name} should use constructor injection',
          suggestion:
              'Add named constructor params: MyService({required Dep dep}) : _dep = dep;',
          isBlocking: false,
        ),
      );
    }
  }

  void _checkLoggingRule(ModuleAnalysis a, List<ArchitectureViolation> out) {
    if (a.type == ModuleType.model || a.type == ModuleType.widget) return;
    if (!a.hasLogging) {
      out.add(
        ArchitectureViolation(
          rule: 'LOGGING_REQUIRED',
          description: 'Non-UI modules must use Logger for structured logging',
          suggestion:
              "Add: Logger.info('${a.primaryClassName ?? 'Module'}: initialized');",
          isBlocking: false,
        ),
      );
    }
  }

  void _checkErrorHandlingRule(
    ModuleAnalysis a,
    List<ArchitectureViolation> out,
  ) {
    if (a.type == ModuleType.model) return;
    if (!a.hasErrorHandling) {
      out.add(
        const ArchitectureViolation(
          rule: 'ERROR_HANDLING_REQUIRED',
          description: 'Module must have try/catch error handling',
          suggestion:
              'Wrap async operations: try { ... } catch (e, st) { Logger.error(..., error: e, stackTrace: st); }',
          isBlocking: false,
        ),
      );
    }
  }

  void _checkDocumentationRule(
    ModuleAnalysis a,
    List<ArchitectureViolation> out,
  ) {
    if (!a.hasDocumentation) {
      out.add(
        ArchitectureViolation(
          rule: 'DOCUMENTATION_REQUIRED',
          description: 'Module must have /// doc comments on class declaration',
          suggestion:
              '/// ${a.primaryClassName ?? "ClassName"} — description of responsibility.',
          isBlocking: false,
        ),
      );
    }
  }

  void _checkNamingConventionRule(
    ModuleAnalysis a,
    List<ArchitectureViolation> out,
  ) {
    final name = a.primaryClassName;
    if (name == null) return;

    if (a.type == ModuleType.workflow && !name.endsWith('Workflow')) {
      out.add(
        ArchitectureViolation(
          rule: 'NAMING_CONVENTION',
          description: 'Workflow classes must be named XxxWorkflow',
          suggestion: 'Rename to: ${name}Workflow',
          isBlocking: false,
        ),
      );
    }
    if (a.type == ModuleType.service && !name.endsWith('Service')) {
      out.add(
        ArchitectureViolation(
          rule: 'NAMING_CONVENTION',
          description: 'Service classes must be named XxxService',
          suggestion: 'Rename to: ${name}Service',
          isBlocking: false,
        ),
      );
    }
  }
}

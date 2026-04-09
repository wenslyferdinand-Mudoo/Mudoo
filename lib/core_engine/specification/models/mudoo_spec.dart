import 'requirement.dart';
import 'constraint.dart';
import 'performance_target.dart';
import 'feature_spec.dart';

/// The living product specification for Mudoo.
/// This is the single source of truth for all product rules,
/// features, requirements, and performance targets.
class MudooSpecification {
  final String projectName;
  final String version;
  final bool offlineFirst;
  final bool privacyFirst;
  final bool localAiOnly;
  final List<FeatureSpec> features;
  final List<PerformanceTarget> performanceTargets;
  final List<Requirement> requirements;
  final List<Constraint> constraints;
  final DateTime createdAt;

  const MudooSpecification({
    required this.projectName,
    required this.version,
    required this.offlineFirst,
    required this.privacyFirst,
    required this.localAiOnly,
    required this.features,
    required this.performanceTargets,
    required this.requirements,
    required this.constraints,
    required this.createdAt,
  });

  /// Look up a feature by name.
  FeatureSpec? featureByName(String name) {
    for (final f in features) {
      if (f.name == name) return f;
    }
    return null;
  }

  /// Look up a performance target by metric key.
  PerformanceTarget? targetFor(String metric) {
    for (final t in performanceTargets) {
      if (t.metric == metric) return t;
    }
    return null;
  }

  /// Returns critical requirements only.
  List<Requirement> get criticalRequirements =>
      requirements.where((r) => r.isCritical).toList();

  /// Returns all active constraints.
  List<Constraint> get activeConstraints =>
      constraints.where((c) => c.active).toList();
}

// ── Official Mudoo Specification Instance ─────────────────────────────────────

/// The canonical Mudoo product specification.
/// Evaluated at startup by [SpecificationRegistry].
final kMudooSpec = MudooSpecification(
  projectName: 'Mudoo',
  version: '1.0.0',
  offlineFirst: true,
  privacyFirst: true,
  localAiOnly: true,
  createdAt: DateTime(2026, 4, 1),
  features: MudooFeatureSpecs.all,
  performanceTargets: MudooPerformanceTargets.all,
  requirements: const [
    Requirement(
      id: 'REQ-001',
      description:
          'All core features must function without internet connectivity',
      priority: RequirementPriority.critical,
    ),
    Requirement(
      id: 'REQ-002',
      description:
          'No user data may be uploaded to external servers automatically',
      priority: RequirementPriority.critical,
    ),
    Requirement(
      id: 'REQ-003',
      description: 'App startup must complete in under 2 seconds',
      priority: RequirementPriority.high,
    ),
    Requirement(
      id: 'REQ-004',
      description: 'Audio playback latency must be below 100ms',
      priority: RequirementPriority.high,
    ),
    Requirement(
      id: 'REQ-005',
      description: 'RAM usage must not exceed 200MB during normal operation',
      priority: RequirementPriority.high,
    ),
    Requirement(
      id: 'REQ-006',
      description: 'All AI/ML processing must execute locally on-device',
      priority: RequirementPriority.critical,
    ),
    Requirement(
      id: 'REQ-007',
      description:
          'Low-priority workflows must be suspended when battery < 20%',
      priority: RequirementPriority.medium,
    ),
    Requirement(
      id: 'REQ-008',
      description:
          'Heavy background analysis must be blocked during audio playback',
      priority: RequirementPriority.high,
    ),
  ],
  constraints: const [
    Constraint(
      id: 'CON-001',
      description: 'No network calls in offline-first features',
      defaultAction: RuleAction.block,
    ),
    Constraint(
      id: 'CON-002',
      description: 'No external AI API calls',
      defaultAction: RuleAction.block,
    ),
    Constraint(
      id: 'CON-003',
      description: 'RAM threshold enforced at 200MB',
      defaultAction: RuleAction.suspend,
    ),
    Constraint(
      id: 'CON-004',
      description: 'Battery < 20% suspends non-critical workflows',
      defaultAction: RuleAction.suspend,
    ),
  ],
);

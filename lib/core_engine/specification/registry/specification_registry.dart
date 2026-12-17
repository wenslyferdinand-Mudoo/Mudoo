import '../models/mudoo_spec.dart';
import '../models/feature_spec.dart';
import '../models/performance_target.dart';
import '../models/requirement.dart';
import '../../../utils/logger.dart';

/// Singleton registry holding the active [MudooSpecification].
/// All engine components, rules, and the orchestrator bridge read from here.
class SpecificationRegistry {
  static final SpecificationRegistry _instance =
      SpecificationRegistry._internal();

  factory SpecificationRegistry() => _instance;
  SpecificationRegistry._internal();

  static SpecificationRegistry get instance => _instance;

  MudooSpecification? _activeSpec;
  bool _initialized = false;

  // ── Initialization ─────────────────────────────────────────

  /// Load the official Mudoo specification into the registry.
  /// Call once at app startup — before Orchestrator.start().
  void initialize([MudooSpecification? spec]) {
    if (_initialized) {
      Logger.warning('SpecificationRegistry: already initialized — skipping');
      return;
    }
    _activeSpec = spec ?? kMudooSpec;
    _initialized = true;
    Logger.info(
      'SpecificationRegistry: loaded "${_activeSpec!.projectName}" v${_activeSpec!.version} '
      '(offline=${_activeSpec!.offlineFirst}, '
      'privacy=${_activeSpec!.privacyFirst}, '
      '${_activeSpec!.requirements.length} requirements, '
      '${_activeSpec!.features.length} features)',
    );
  }

  // ── Spec access ────────────────────────────────────────────

  MudooSpecification get spec {
    assert(
      _initialized,
      'SpecificationRegistry not initialized. Call initialize() first.',
    );
    return _activeSpec!;
  }

  bool get isInitialized => _initialized;
  bool get offlineFirst => _activeSpec?.offlineFirst ?? true;
  bool get privacyFirst => _activeSpec?.privacyFirst ?? true;
  bool get localAiOnly => _activeSpec?.localAiOnly ?? true;

  // ── Convenience lookups ───────────────────────────────────

  FeatureSpec? featureByName(String name) => _activeSpec?.featureByName(name);

  PerformanceTarget? targetFor(String metric) => _activeSpec?.targetFor(metric);

  List<Requirement> get criticalRequirements =>
      _activeSpec?.criticalRequirements ?? [];

  // ── Dynamic overrides (for testing / feature flags) ───────

  /// Replace the active spec — use only in tests or feature flag contexts.
  void override(MudooSpecification spec) {
    _activeSpec = spec;
    Logger.warning(
      'SpecificationRegistry: spec overridden (${spec.projectName})',
    );
  }

  /// Reset registry (for tests only).
  void reset() {
    _activeSpec = null;
    _initialized = false;
  }
}

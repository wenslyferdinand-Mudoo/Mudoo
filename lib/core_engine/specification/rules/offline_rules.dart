import '../models/constraint.dart';
import '../models/feature_spec.dart';
import '../models/mudoo_spec.dart';

/// Offline Rules — enforces offline-first behaviour.
/// When the network is unavailable, any feature requiring internet is suspended.
/// When offlineFirst = true, internet-requiring features are fully blocked.
class OfflineRules {
  final MudooSpecification spec;

  const OfflineRules(this.spec);

  // ── Rule: Network availability ────────────────────────────

  /// Validate whether [feature] can run given [networkAvailable].
  RuleResult validateFeatureAvailability(
    FeatureSpec feature, {
    required bool networkAvailable,
  }) {
    if (!feature.requiresInternet) return const RuleResult.pass();

    if (spec.offlineFirst) {
      return RuleResult.block(
        'Offline-first violation: "${feature.name}" requires internet '
        'but offlineFirst policy is active.',
        fix: 'Re-implement "${feature.name}" without network dependency.',
      );
    }

    if (!networkAvailable) {
      return RuleResult.suspend(
        '"${feature.name}" requires internet but device is offline.',
        fix: 'Queue workflow for execution when connectivity is restored.',
      );
    }

    return const RuleResult.pass();
  }

  // ── Rule: Workflow network guard ──────────────────────────

  /// Block a workflow execution if it requires network and none is available.
  RuleResult validateWorkflow({
    required String workflowName,
    required bool requiresNetwork,
    required bool networkAvailable,
  }) {
    if (!requiresNetwork) return const RuleResult.pass();

    if (spec.offlineFirst) {
      return RuleResult.block(
        'Offline-first: workflow "$workflowName" requires network — blocked.',
        fix: 'All workflows must be network-independent.',
      );
    }

    if (!networkAvailable) {
      return RuleResult.suspend(
        'Workflow "$workflowName" suspended — no network available.',
        fix: 'Workflow will resume when connectivity is restored.',
      );
    }

    return const RuleResult.pass();
  }

  // ── Rule: Batch validation ────────────────────────────────

  /// Validate all features against current connectivity.
  List<RuleResult> validateAllFeatures({required bool networkAvailable}) {
    final results = <RuleResult>[];
    for (final feature in spec.features) {
      final r = validateFeatureAvailability(
        feature,
        networkAvailable: networkAvailable,
      );
      if (!r.passed) results.add(r);
    }
    return results;
  }
}

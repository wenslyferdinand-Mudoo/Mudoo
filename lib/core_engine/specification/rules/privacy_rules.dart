import '../models/constraint.dart';
import '../models/feature_spec.dart';
import '../models/mudoo_spec.dart';

/// Privacy Rules — enforces Mudoo's privacy-first policy.
/// Rule: No feature that requires internet may run when privacyFirst = true.
class PrivacyRules {
  final MudooSpecification spec;

  const PrivacyRules(this.spec);

  // ── Rule: Feature internet access ─────────────────────────

  /// Validate that [feature] respects the privacy-first policy.
  RuleResult validateFeature(FeatureSpec feature) {
    if (!spec.privacyFirst) return const RuleResult.pass();

    if (feature.requiresInternet) {
      return RuleResult.block(
        'Privacy violation: "${feature.name}" requires internet '
        'but privacyFirst policy is active.',
        fix: 'Implement "${feature.name}" using local-only data sources.',
      );
    }

    if (!feature.localProcessing) {
      return const RuleResult.warn(
        'Privacy advisory: feature does not declare local processing. '
        'Ensure no remote calls are made.',
      );
    }

    return const RuleResult.pass();
  }

  // ── Rule: External AI call guard ──────────────────────────

  /// Block external AI API calls — all AI must be local.
  RuleResult validateAiCall({required bool isLocalCall}) {
    if (!isLocalCall) {
      return const RuleResult.block(
        'Privacy violation: External AI API call attempted. '
        'All AI processing must run on-device.',
        fix: 'Use local models only (PredictionEngine, MusicDnaEngine, MoodEngine).',
      );
    }
    return const RuleResult.pass();
  }

  // ── Rule: Data upload guard ───────────────────────────────

  /// Block any automatic data upload.
  RuleResult validateDataUpload({required bool isAutomatic}) {
    if (isAutomatic) {
      return const RuleResult.block(
        'Privacy violation: Automatic data upload is forbidden. '
        'Requirement REQ-002.',
        fix: 'All data export must be explicit, user-initiated.',
      );
    }
    return const RuleResult.pass();
  }

  /// Run all privacy checks and return all failures.
  List<RuleResult> validateAll(List<FeatureSpec> features) {
    final results = <RuleResult>[];
    for (final feature in features) {
      final r = validateFeature(feature);
      if (!r.passed) results.add(r);
    }
    return results;
  }
}

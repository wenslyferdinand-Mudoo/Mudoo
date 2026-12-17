import '../models/requirement.dart';
import '../models/constraint.dart';
import '../registry/specification_registry.dart';
import '../../../utils/logger.dart';

/// Tracks requirement compliance state at runtime.
class RequirementStatus {
  final Requirement requirement;
  bool compliant;
  String? lastViolationNote;
  int violationCount;

  RequirementStatus(this.requirement) : compliant = true, violationCount = 0;

  void markViolated(String note) {
    compliant = false;
    lastViolationNote = note;
    violationCount++;
  }

  void markCompliant() {
    compliant = true;
    lastViolationNote = null;
  }
}

/// Requirement Engine — tracks and enforces product requirements at runtime.
/// Monitors requirement compliance and reports violations.
class RequirementEngine {
  final SpecificationRegistry _registry;
  final Map<String, RequirementStatus> _statusMap = {};

  RequirementEngine({SpecificationRegistry? registry})
    : _registry = registry ?? SpecificationRegistry.instance {
    _initialize();
  }

  void _initialize() {
    final spec = _registry.spec;
    for (final req in spec.requirements) {
      _statusMap[req.id] = RequirementStatus(req);
    }
    Logger.info(
      'RequirementEngine: tracking ${_statusMap.length} requirement(s)',
    );
  }

  // ── Compliance tracking ────────────────────────────────────

  /// Report a violation for requirement [id].
  void reportViolation(String requirementId, String note) {
    final status = _statusMap[requirementId];
    if (status == null) {
      Logger.warning('RequirementEngine: unknown requirement "$requirementId"');
      return;
    }
    status.markViolated(note);
    Logger.warning(
      'RequirementEngine: [${status.requirement.priority.name.toUpperCase()}] '
      '$requirementId violated — $note',
    );
  }

  /// Mark requirement [id] as currently compliant.
  void reportCompliant(String requirementId) {
    _statusMap[requirementId]?.markCompliant();
  }

  // ── Queries ────────────────────────────────────────────────

  List<RequirementStatus> get allStatuses => _statusMap.values.toList();

  List<RequirementStatus> get violations =>
      _statusMap.values.where((s) => !s.compliant).toList();

  List<RequirementStatus> get criticalViolations => _statusMap.values
      .where((s) => !s.compliant && s.requirement.isCritical)
      .toList();

  bool get hasCriticalViolations => criticalViolations.isNotEmpty;

  double get complianceRate {
    if (_statusMap.isEmpty) return 1.0;
    final compliantCount = _statusMap.values.where((s) => s.compliant).length;
    return compliantCount / _statusMap.length;
  }

  // ── Validation helpers ────────────────────────────────────

  /// Validate offline-first requirement (REQ-001).
  RuleResult validateOfflineFirst({required bool networkUsedForCoreFeature}) {
    if (networkUsedForCoreFeature) {
      reportViolation('REQ-001', 'Core feature used network');
      return const RuleResult.block(
        'REQ-001: Core feature attempted to use network connectivity.',
        fix: 'All core features must function without internet.',
      );
    }
    reportCompliant('REQ-001');
    return const RuleResult.pass();
  }

  /// Validate privacy-first requirement (REQ-002).
  RuleResult validateNoAutoUpload({required bool autoUploadAttempted}) {
    if (autoUploadAttempted) {
      reportViolation('REQ-002', 'Automatic data upload attempted');
      return const RuleResult.block(
        'REQ-002: Automatic data upload is forbidden.',
        fix: 'Remove automatic upload — user consent required.',
      );
    }
    reportCompliant('REQ-002');
    return const RuleResult.pass();
  }

  /// Validate local AI requirement (REQ-006).
  RuleResult validateLocalAiOnly({required bool externalApiCalled}) {
    if (externalApiCalled) {
      reportViolation('REQ-006', 'External AI API call made');
      return const RuleResult.block(
        'REQ-006: All AI must run locally on-device.',
        fix: 'Use PredictionEngine / MusicDnaEngine / MoodEngine instead.',
      );
    }
    reportCompliant('REQ-006');
    return const RuleResult.pass();
  }
}

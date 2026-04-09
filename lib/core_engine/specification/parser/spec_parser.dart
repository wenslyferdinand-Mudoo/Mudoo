import 'dart:convert';
import 'dart:io';
import '../models/mudoo_spec.dart';
import '../models/requirement.dart';
import '../models/constraint.dart';
import '../models/performance_target.dart';
import '../models/feature_spec.dart';
import '../../../utils/logger.dart';

/// Parses a `mudoo_spec.json` file into a [MudooSpecification].
/// Allows teams to define the spec externally and load it at startup.
///
/// JSON Schema example:
/// ```json
/// {
///   "projectName": "Mudoo",
///   "version": "1.0.0",
///   "offlineFirst": true,
///   "privacyFirst": true,
///   "localAiOnly": true,
///   "features": [{ "name": "Music Playback", "requiresInternet": false, "localProcessing": true }],
///   "performanceTargets": [{ "metric": "startup_time", "targetValue": 2000, "unit": "ms" }],
///   "requirements": [{ "id": "REQ-001", "description": "...", "priority": "critical" }],
///   "constraints": [{ "id": "CON-001", "description": "...", "defaultAction": "block" }]
/// }
/// ```
class SpecParser {
  // ── File-based parsing ─────────────────────────────────────

  /// Parse a `mudoo_spec.json` file at [filePath].
  Future<MudooSpecification?> parseFile(String filePath) async {
    final file = File(filePath);
    if (!file.existsSync()) {
      Logger.warning('SpecParser: spec file not found at $filePath');
      return null;
    }
    try {
      final raw = await file.readAsString();
      return parseJson(raw);
    } catch (e, st) {
      Logger.error(
        'SpecParser: failed to parse $filePath',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }

  // ── JSON parsing ───────────────────────────────────────────

  /// Parse a JSON string into a [MudooSpecification].
  MudooSpecification? parseJson(String jsonString) {
    try {
      final map = jsonDecode(jsonString) as Map<String, dynamic>;
      return _fromMap(map);
    } catch (e, st) {
      Logger.error('SpecParser: JSON parse error', error: e, stackTrace: st);
      return null;
    }
  }

  // ── Serialization ─────────────────────────────────────────

  /// Serialize [spec] to a JSON string (for export / documentation).
  String toJson(MudooSpecification spec) {
    final map = {
      'projectName': spec.projectName,
      'version': spec.version,
      'offlineFirst': spec.offlineFirst,
      'privacyFirst': spec.privacyFirst,
      'localAiOnly': spec.localAiOnly,
      'features': spec.features.map(_featureToMap).toList(),
      'performanceTargets': spec.performanceTargets.map(_targetToMap).toList(),
      'requirements': spec.requirements.map(_requirementToMap).toList(),
      'constraints': spec.constraints.map(_constraintToMap).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  // ── Private deserializers ──────────────────────────────────

  MudooSpecification _fromMap(Map<String, dynamic> map) {
    return MudooSpecification(
      projectName: map['projectName'] as String? ?? 'Mudoo',
      version: map['version'] as String? ?? '1.0.0',
      offlineFirst: map['offlineFirst'] as bool? ?? true,
      privacyFirst: map['privacyFirst'] as bool? ?? true,
      localAiOnly: map['localAiOnly'] as bool? ?? true,
      createdAt: DateTime.now(),
      features: _parseList(map['features'], _featureFromMap),
      performanceTargets: _parseList(map['performanceTargets'], _targetFromMap),
      requirements: _parseList(map['requirements'], _requirementFromMap),
      constraints: _parseList(map['constraints'], _constraintFromMap),
    );
  }

  List<T> _parseList<T>(dynamic raw, T Function(Map<String, dynamic>) fromMap) {
    if (raw == null) return [];
    return (raw as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(fromMap)
        .toList();
  }

  FeatureSpec _featureFromMap(Map<String, dynamic> m) => FeatureSpec(
    name: m['name'] as String,
    requiresInternet: m['requiresInternet'] as bool? ?? false,
    localProcessing: m['localProcessing'] as bool? ?? true,
    enabled: m['enabled'] as bool? ?? true,
  );

  PerformanceTarget _targetFromMap(Map<String, dynamic> m) => PerformanceTarget(
    m['metric'] as String,
    (m['targetValue'] as num).toDouble(),
    unit: m['unit'] as String? ?? '',
    lowerIsBetter: m['lowerIsBetter'] as bool? ?? true,
  );

  Requirement _requirementFromMap(Map<String, dynamic> m) => Requirement(
    id: m['id'] as String,
    description: m['description'] as String,
    priority: _parsePriority(m['priority'] as String? ?? 'medium'),
    enforceable: m['enforceable'] as bool? ?? true,
  );

  Constraint _constraintFromMap(Map<String, dynamic> m) => Constraint(
    id: m['id'] as String,
    description: m['description'] as String,
    defaultAction: _parseAction(m['defaultAction'] as String? ?? 'warn'),
    active: m['active'] as bool? ?? true,
  );

  RequirementPriority _parsePriority(String raw) {
    switch (raw.toLowerCase()) {
      case 'critical':
        return RequirementPriority.critical;
      case 'high':
        return RequirementPriority.high;
      case 'low':
        return RequirementPriority.low;
      default:
        return RequirementPriority.medium;
    }
  }

  RuleAction _parseAction(String raw) {
    switch (raw.toLowerCase()) {
      case 'block':
        return RuleAction.block;
      case 'suspend':
        return RuleAction.suspend;
      case 'warn':
        return RuleAction.warn;
      default:
        return RuleAction.none;
    }
  }

  // ── Serializers ────────────────────────────────────────────

  Map<String, dynamic> _featureToMap(FeatureSpec f) => {
    'name': f.name,
    'requiresInternet': f.requiresInternet,
    'localProcessing': f.localProcessing,
    'enabled': f.enabled,
  };

  Map<String, dynamic> _targetToMap(PerformanceTarget t) => {
    'metric': t.metric,
    'targetValue': t.targetValue,
    'unit': t.unit,
    'lowerIsBetter': t.lowerIsBetter,
  };

  Map<String, dynamic> _requirementToMap(Requirement r) => {
    'id': r.id,
    'description': r.description,
    'priority': r.priority.name,
    'enforceable': r.enforceable,
  };

  Map<String, dynamic> _constraintToMap(Constraint c) => {
    'id': c.id,
    'description': c.description,
    'defaultAction': c.defaultAction.name,
    'active': c.active,
  };
}

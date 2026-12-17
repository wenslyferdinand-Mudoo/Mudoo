import 'dart:io';
import '../models/mudoo_spec.dart';
import '../models/constraint.dart';
import '../models/requirement.dart';
import '../../../utils/logger.dart';

/// A single compliance result for one requirement.
class RequirementCompliance {
  final Requirement requirement;
  final bool compliant;
  final String? note;

  const RequirementCompliance({
    required this.requirement,
    required this.compliant,
    this.note,
  });
}

/// Full compliance report snapshot.
class ComplianceSnapshot {
  final MudooSpecification spec;
  final List<RequirementCompliance> results;
  final List<RuleResult> ruleViolations;
  final DateTime generatedAt;

  ComplianceSnapshot({
    required this.spec,
    required this.results,
    required this.ruleViolations,
  }) : generatedAt = DateTime.now();

  int get totalRequirements => results.length;
  int get compliantCount => results.where((r) => r.compliant).length;
  int get violationCount => results.where((r) => !r.compliant).length;

  double get healthScore {
    if (totalRequirements == 0) return 1.0;
    return compliantCount / totalRequirements;
  }

  String get healthLabel {
    final s = healthScore;
    if (s >= 0.95) return 'EXCELLENT';
    if (s >= 0.80) return 'GOOD';
    if (s >= 0.60) return 'FAIR';
    return 'CRITICAL';
  }
}

/// Generates compliance Markdown reports for the spec system.
/// Primary output: `docs/spec_reports/mudoo_compliance.md`
class SpecReportGenerator {
  final String projectPath;

  SpecReportGenerator({required this.projectPath});

  String get _reportsDir => '$projectPath/docs/spec_reports';

  // ── Report generation ──────────────────────────────────────

  /// Generate and write the full compliance report.
  Future<String> generateComplianceReport(ComplianceSnapshot snapshot) async {
    final content = _renderCompliance(snapshot);
    final path = await _writeFile('mudoo_compliance.md', content);
    Logger.info('SpecReportGenerator: compliance report → $path');
    return path;
  }

  /// Generate a quick spec summary (for logs/DevTools).
  String buildSpecSummary(MudooSpecification spec) {
    final sb = StringBuffer();
    sb.writeln('=== MUDOO SPECIFICATION SUMMARY ===');
    sb.writeln('Project: ${spec.projectName} v${spec.version}');
    sb.writeln(
      'Policies: offline=${spec.offlineFirst}, '
      'privacy=${spec.privacyFirst}, '
      'localAI=${spec.localAiOnly}',
    );
    sb.writeln('Features: ${spec.features.length}');
    sb.writeln('Requirements: ${spec.requirements.length}');
    sb.writeln('Performance targets: ${spec.performanceTargets.length}');
    sb.writeln('Constraints: ${spec.constraints.length}');
    return sb.toString();
  }

  // ── Renderer ───────────────────────────────────────────────

  String _renderCompliance(ComplianceSnapshot s) {
    final sb = StringBuffer();
    sb.writeln('# MUDOO COMPLIANCE REPORT');
    sb.writeln('');
    sb.writeln('> Generated: ${s.generatedAt.toIso8601String()}');
    sb.writeln('> Spec: **${s.spec.projectName}** v${s.spec.version}');
    sb.writeln('');

    // Health score
    sb.writeln('## Architecture Health');
    sb.writeln('');
    sb.writeln('| Metric | Value |');
    sb.writeln('|--------|-------|');
    sb.writeln(
      '| Health Score | ${(s.healthScore * 100).toStringAsFixed(0)}% — **${s.healthLabel}** |',
    );
    sb.writeln('| Requirements | ${s.totalRequirements} |');
    sb.writeln('| Compliant | ✅ ${s.compliantCount} |');
    sb.writeln(
      '| Violations | ${s.violationCount > 0 ? "❌" : "✅"} ${s.violationCount} |',
    );
    sb.writeln('| Rule Violations | ${s.ruleViolations.length} |');
    sb.writeln('');

    // Policies
    sb.writeln('## Active Policies');
    sb.writeln('');
    sb.writeln(
      '- ${s.spec.offlineFirst ? "✅" : "❌"} **Offline-First** — all features work without internet',
    );
    sb.writeln(
      '- ${s.spec.privacyFirst ? "✅" : "❌"} **Privacy-First** — no automatic data upload',
    );
    sb.writeln(
      '- ${s.spec.localAiOnly ? "✅" : "❌"} **Local AI Only** — all AI runs on-device',
    );
    sb.writeln('');

    // Requirements
    sb.writeln('## Requirements');
    sb.writeln('');
    for (final r in s.results) {
      final icon = r.compliant ? '✅' : '❌';
      sb.writeln(
        '$icon **[${r.requirement.id}]** ${r.requirement.description}',
      );
      if (!r.compliant && r.note != null) {
        sb.writeln('  > ⚠️ ${r.note}');
      }
    }
    sb.writeln('');

    // Rule violations
    if (s.ruleViolations.isNotEmpty) {
      sb.writeln('## Active Rule Violations');
      sb.writeln('');
      for (final v in s.ruleViolations) {
        final icon = v.action == RuleAction.block ? '🚫' : '⚠️';
        sb.writeln('$icon **[${v.action.name.toUpperCase()}]** ${v.violation}');
        if (v.suggestion != null) {
          sb.writeln('  > _Fix:_ ${v.suggestion}');
        }
        sb.writeln('');
      }
    }

    // Performance targets
    sb.writeln('## Performance Targets');
    sb.writeln('');
    for (final t in s.spec.performanceTargets) {
      sb.writeln(
        '- **${t.metric}**: ${t.lowerIsBetter ? "<" : ">"} ${t.targetValue}${t.unit.isNotEmpty ? " ${t.unit}" : ""}',
      );
    }
    sb.writeln('');

    sb.writeln('---');
    sb.writeln('*Auto-generated by Mudoo Living Specification System*');
    return sb.toString();
  }

  // ── File I/O ───────────────────────────────────────────────

  Future<String> _writeFile(String filename, String content) async {
    final dir = Directory(_reportsDir);
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    final file = File('$_reportsDir/$filename');
    await file.writeAsString(content);
    return file.path;
  }
}

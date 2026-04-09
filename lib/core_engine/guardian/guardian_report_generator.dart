import 'dart:io';
import 'project_scanner.dart';
import 'architecture_validator.dart';
import 'code_quality_analyzer.dart';
import 'intelligence_detector.dart';
import '../../utils/logger.dart';

/// Complete guardian pipeline result.
class GuardianReport {
  final ProjectScanResult scan;
  final ArchitectureValidationResult architecture;
  final CodeQualityResult quality;
  final IntelligenceReport intelligence;
  final int safeFixesApplied;
  final DateTime generatedAt;

  GuardianReport({
    required this.scan,
    required this.architecture,
    required this.quality,
    required this.intelligence,
    required this.safeFixesApplied,
  }) : generatedAt = DateTime.now();

  int get totalIssues =>
      architecture.findings.length + quality.issues.length;

  double get overallScore => architecture.architectureScore;

  String get status {
    if (overallScore >= 9.0) return '✅ EXCELLENT';
    if (overallScore >= 7.5) return '🟡 GOOD';
    if (overallScore >= 5.0) return '🟠 FAIR';
    return '🔴 CRITICAL';
  }
}

/// Generates the daily engineering report at:
///   docs/reports/mudoo_daily_engineering_report.md
class GuardianReportGenerator {
  final String projectPath;

  GuardianReportGenerator({required this.projectPath});

  String get _reportsDir => '$projectPath/docs/reports';

  // ── Report generation ──────────────────────────────────────

  Future<String> generate(GuardianReport report) async {
    final content = _render(report);
    final path = await _writeFile(content);
    Logger.info('GuardianReportGenerator: report → $path');
    return path;
  }

  // ── Renderer ───────────────────────────────────────────────

  String _render(GuardianReport r) {
    final sb = StringBuffer();
    final now = r.generatedAt;

    sb.writeln('# MUDOO ENGINEERING REPORT');
    sb.writeln('');
    sb.writeln('> **Date:** ${_fmt(now)}');
    sb.writeln('> **Guardian:** Mudoo Startup Guardian v1.0');
    sb.writeln('> **Status:** ${r.status}');
    sb.writeln('');

    // ── Summary ─────────────────────────────────────────────
    sb.writeln('## Summary');
    sb.writeln('');
    sb.writeln('| Metric | Value |');
    sb.writeln('|--------|-------|');
    sb.writeln('| Scan Status | ✅ OK |');
    sb.writeln('| Files Analyzed | ${r.scan.totalFiles} |');
    sb.writeln('| Total Lines | ${r.scan.totalLines} |');
    sb.writeln('| Issues Detected | ${r.totalIssues} |');
    sb.writeln('| Safe Fixes Applied | ${r.safeFixesApplied} |');
    sb.writeln('| Architecture Score | **${r.overallScore.toStringAsFixed(1)} / 10** |');
    sb.writeln('| Quality Issues | ${r.quality.issues.length} (${r.quality.autoFixableCount} auto-fixable) |');
    sb.writeln('| Module Proposals | ${r.intelligence.proposals.length} |');
    sb.writeln('');

    // ── Layer distribution ──────────────────────────────────
    sb.writeln('## Project Structure');
    sb.writeln('');
    r.scan.layerDistribution.forEach((layer, count) {
      sb.writeln('- **$layer**: $count files');
    });
    if (r.scan.hasOrphanedFiles) {
      sb.writeln('');
      sb.writeln('### ⚠️ Orphaned Files');
      for (final f in r.scan.orphanedFiles) {
        sb.writeln('- `$f`');
      }
    }
    sb.writeln('');

    // ── Architecture ─────────────────────────────────────────
    sb.writeln('## Architecture Validation');
    sb.writeln('');
    sb.writeln(
      '**Score: ${r.architecture.architectureScore.toStringAsFixed(1)}/10 '
      '— ${r.architecture.scoreLabel}**',
    );
    sb.writeln('');
    if (r.architecture.findings.isEmpty) {
      sb.writeln('✅ No architecture issues detected.');
    } else {
      for (final f in r.architecture.violations) {
        sb.writeln('- 🚫 **[VIOLATION]** `${f.file}` — ${f.description}');
        sb.writeln('  > _Fix:_ ${f.recommendation}');
      }
      for (final f in r.architecture.warnings) {
        sb.writeln('- ⚠️ **[WARNING]** `${f.file}` — ${f.description}');
        sb.writeln('  > _Fix:_ ${f.recommendation}');
      }
      for (final f in r.architecture.suggestions) {
        sb.writeln('- 💡 **[SUGGESTION]** `${f.file}` — ${f.description}');
      }
    }
    sb.writeln('');

    // ── Quality issues ───────────────────────────────────────
    sb.writeln('## Code Quality Analysis');
    sb.writeln('');
    if (r.quality.issues.isEmpty) {
      sb.writeln('✅ No quality issues detected.');
    } else {
      for (final issue in r.quality.issues) {
        final tag = issue.autoFixable ? '🔧 AUTO' : '👁️ MANUAL';
        sb.writeln('- $tag **[${issue.category}]** `${issue.file}`');
        sb.writeln('  > ${issue.description}');
        if (issue.suggestedFix != null) {
          sb.writeln('  > _Fix:_ ${issue.suggestedFix}');
        }
        sb.writeln('');
      }
    }

    // ── Intelligence proposals ───────────────────────────────
    if (r.intelligence.hasProposals) {
      sb.writeln('## 🧠 Missing Intelligence — Module Proposals');
      sb.writeln('');
      for (final p in r.intelligence.proposals) {
        sb.writeln('### ${p.moduleName}');
        sb.writeln('');
        sb.writeln('- **Priority:** ${p.priority.toUpperCase()}');
        sb.writeln('- **Path:** `${p.suggestedPath}`');
        sb.writeln('- **Reason:** ${p.reason}');
        sb.writeln('- **Benefit:** ${p.benefit}');
        sb.writeln('');
      }
    }

    // ── Evolution ────────────────────────────────────────────
    sb.writeln('## Self-Evolution Report');
    sb.writeln('');
    final evo = r.intelligence.evolution;
    if (evo.recentlyAdded.isNotEmpty) {
      sb.writeln('### Modules Added Since Last Scan');
      for (final m in evo.recentlyAdded) {
        sb.writeln('- ✅ `$m`');
      }
      sb.writeln('');
    }
    sb.writeln('### 🚀 Next Recommended Step');
    sb.writeln('');
    sb.writeln('> ${evo.nextRecommendation}');
    sb.writeln('');

    sb.writeln('---');
    sb.writeln('*Auto-generated by Mudoo Startup Guardian — ${_fmt(now)}*');
    return sb.toString();
  }

  // ── File I/O ───────────────────────────────────────────────

  Future<String> _writeFile(String content) async {
    final dir = Directory(_reportsDir);
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    final file = File('$_reportsDir/mudoo_daily_engineering_report.md');
    await file.writeAsString(content);
    return file.path;
  }

  String _fmt(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')} '
      '${dt.hour.toString().padLeft(2, '0')}:'
      '${dt.minute.toString().padLeft(2, '0')}';
}

import 'dart:io';
import 'update_scheduler.dart';
import '../../utils/logger.dart';

/// Findings from one update cycle phase.
class UpdatePhaseResult {
  final String phase;
  final List<String> bugsFixed;
  final List<String> optimizationsApplied;
  final List<String> pendingSuggestions;
  final List<String> filesModified;
  final bool requiresApproval;

  const UpdatePhaseResult({
    required this.phase,
    this.bugsFixed = const [],
    this.optimizationsApplied = const [],
    this.pendingSuggestions = const [],
    this.filesModified = const [],
    this.requiresApproval = false,
  });
}

/// Full 60-day cycle report data.
class UpdateCycleReport {
  final int cycleNumber;
  final DateTime cycleDate;
  final UpdateSchedulerState schedulerState;
  final List<UpdatePhaseResult> phases;
  final Map<String, String> performanceMetrics;
  final List<String> techStackRecommendations;
  final String nextCycleFocus;

  UpdateCycleReport({
    required this.cycleNumber,
    required this.schedulerState,
    required this.phases,
    this.performanceMetrics = const {},
    this.techStackRecommendations = const [],
    this.nextCycleFocus = '',
  })  : cycleDate = DateTime.now();

  int get totalBugsFixed =>
      phases.fold(0, (sum, p) => sum + p.bugsFixed.length);

  int get totalOptimizations =>
      phases.fold(0, (sum, p) => sum + p.optimizationsApplied.length);

  int get totalSuggestions =>
      phases.fold(0, (sum, p) => sum + p.pendingSuggestions.length);

  bool get hasApprovalRequired =>
      phases.any((p) => p.requiresApproval);
}

/// Generates docs/reports/mudoo_update_report.md after each 60-day cycle.
class UpdateReportGenerator {
  final String projectPath;

  UpdateReportGenerator({required this.projectPath});

  String get _reportsDir => '$projectPath/docs/reports';

  Future<String> generate(UpdateCycleReport report) async {
    final content = _render(report);
    final path = await _write(content, report.cycleNumber);
    Logger.info('UpdateReportGenerator: report written → $path');
    return path;
  }

  String _render(UpdateCycleReport r) {
    final sb = StringBuffer();

    sb.writeln('# MUDOO 60-DAY UPDATE REPORT — CYCLE #${r.cycleNumber}');
    sb.writeln('');
    sb.writeln('> **Date:** ${_fmt(r.cycleDate)}');
    sb.writeln('> **Next Cycle:** ${_fmt(r.schedulerState.nextCycleDate)}');
    if (r.hasApprovalRequired) {
      sb.writeln('> ⚠️ **Manual approval required for some changes — see below.**');
    }
    sb.writeln('');

    // ── Summary ────────────────────────────────────────────
    sb.writeln('## Summary');
    sb.writeln('');
    sb.writeln('| Metric | Value |');
    sb.writeln('|--------|-------|');
    sb.writeln('| Cycle # | ${r.cycleNumber} |');
    sb.writeln('| Bugs Fixed | ✅ ${r.totalBugsFixed} |');
    sb.writeln('| Optimizations Applied | ✅ ${r.totalOptimizations} |');
    sb.writeln('| Pending Suggestions | ⚠️ ${r.totalSuggestions} |');
    sb.writeln('| Requires Approval | ${r.hasApprovalRequired ? "⚠️ YES" : "✅ NO"} |');
    sb.writeln('');

    // ── Phase results ──────────────────────────────────────
    sb.writeln('## Phase Results');
    sb.writeln('');
    for (final phase in r.phases) {
      sb.writeln('### ${phase.phase}');
      sb.writeln('');

      if (phase.requiresApproval) {
        sb.writeln('> ⚠️ **Approval required before executing changes in this phase.**');
        sb.writeln('');
      }

      if (phase.bugsFixed.isNotEmpty) {
        sb.writeln('**Bugs Fixed:**');
        for (final bug in phase.bugsFixed) {
          sb.writeln('- ✅ $bug');
        }
        sb.writeln('');
      }

      if (phase.optimizationsApplied.isNotEmpty) {
        sb.writeln('**Optimizations Applied:**');
        for (final opt in phase.optimizationsApplied) {
          sb.writeln('- ✅ $opt');
        }
        sb.writeln('');
      }

      if (phase.filesModified.isNotEmpty) {
        sb.writeln('**Files Modified:**');
        for (final f in phase.filesModified) {
          sb.writeln('- `$f`');
        }
        sb.writeln('');
      }

      if (phase.pendingSuggestions.isNotEmpty) {
        sb.writeln('**Pending Suggestions:**');
        for (final s in phase.pendingSuggestions) {
          sb.writeln('- 💡 $s');
        }
        sb.writeln('');
      }
    }

    // ── Performance metrics ────────────────────────────────
    if (r.performanceMetrics.isNotEmpty) {
      sb.writeln('## Performance Metrics');
      sb.writeln('');
      sb.writeln('| Metric | Value |');
      sb.writeln('|--------|-------|');
      r.performanceMetrics.forEach((k, v) {
        sb.writeln('| $k | $v |');
      });
      sb.writeln('');
    }

    // ── Tech stack ─────────────────────────────────────────
    if (r.techStackRecommendations.isNotEmpty) {
      sb.writeln('## Tech Stack Recommendations (2026)');
      sb.writeln('');
      for (final rec in r.techStackRecommendations) {
        sb.writeln('- 🔧 $rec');
      }
      sb.writeln('');
    }

    // ── Next cycle focus ───────────────────────────────────
    sb.writeln('## Next Cycle Focus');
    sb.writeln('');
    sb.writeln('> ${r.nextCycleFocus.isNotEmpty ? r.nextCycleFocus : "Run full guardian scan at next 60-day cycle."}');
    sb.writeln('');

    sb.writeln('---');
    sb.writeln(
      '*Auto-generated by Mudoo 60-Day Update Cycle — ${_fmt(r.cycleDate)}*',
    );
    return sb.toString();
  }

  Future<String> _write(String content, int cycleNumber) async {
    final dir = Directory(_reportsDir);
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    final file =
        File('$_reportsDir/mudoo_update_cycle_$cycleNumber.md');
    await file.writeAsString(content);
    // Also overwrite the latest
    await File('$_reportsDir/mudoo_update_report.md').writeAsString(content);
    return file.path;
  }

  String _fmt(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';
}

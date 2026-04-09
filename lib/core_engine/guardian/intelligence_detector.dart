import 'dart:convert';
import 'dart:io';
import 'project_scanner.dart';
import '../../utils/logger.dart';

/// A proposed new module from the intelligence detector.
class ModuleProposal {
  final String moduleName;
  final String suggestedPath;
  final String reason;
  final String benefit;
  final String priority; // 'critical' | 'high' | 'medium' | 'low'

  const ModuleProposal({
    required this.moduleName,
    required this.suggestedPath,
    required this.reason,
    required this.benefit,
    required this.priority,
  });

  @override
  String toString() => '[$priority] $moduleName — $reason';
}

/// Phase 8 evolution state — tracks what modules exist over time.
class EvolutionState {
  final List<String> knownModules;
  final List<String> recentlyAdded;
  final String nextRecommendation;
  final DateTime lastUpdated;

  const EvolutionState({
    required this.knownModules,
    required this.recentlyAdded,
    required this.nextRecommendation,
    required this.lastUpdated,
  });
}

/// Intelligence detection + self-evolution result.
class IntelligenceReport {
  final List<ModuleProposal> proposals;
  final EvolutionState evolution;
  final DateTime generatedAt;

  IntelligenceReport({
    required this.proposals,
    required this.evolution,
  }) : generatedAt = DateTime.now();

  bool get hasProposals => proposals.isNotEmpty;
}

/// Phase 4 + Phase 8 — Intelligence Detector & Evolution Tracker.
///
/// Detects what SHOULD exist but doesn't, based on what already exists.
/// Also learns project evolution over time.
///
/// ABSOLUTE SAFETY: never creates files, only proposes.
class IntelligenceDetector {
  final String projectPath;

  IntelligenceDetector({required this.projectPath});

  String get _stateFile => '$projectPath/.guardian_state.json';

  // ── Intelligence rule: presence → expected companion ─────

  static const _intelligenceRules = [
    _IntelligenceRule(
      trigger: 'playback',
      companion: 'analytics',
      proposal: ModuleProposal(
        moduleName: 'analytics_workflow.dart',
        suggestedPath: 'lib/core_engine/workflows/analytics_workflow.dart',
        reason: 'Playback detected but analytics workflow missing',
        benefit: 'Track listening patterns, skip rates, session durations',
        priority: 'high',
      ),
    ),
    _IntelligenceRule(
      trigger: 'scan_workflow',
      companion: 'incremental_scan',
      proposal: ModuleProposal(
        moduleName: 'incremental_scan_workflow.dart',
        suggestedPath: 'lib/core_engine/workflows/incremental_scan_workflow.dart',
        reason: 'Full scan detected — incremental scan missing',
        benefit: 'Scan only new/changed files, reduce battery usage',
        priority: 'medium',
      ),
    ),
    _IntelligenceRule(
      trigger: 'ai_playlist',
      companion: 'music_dna',
      proposal: ModuleProposal(
        moduleName: 'music_dna_engine.dart',
        suggestedPath: 'lib/core_engine/intelligence/music_dna_engine.dart',
        reason: 'AI playlist exists — Music DNA engine missing',
        benefit: 'Enable acoustic similarity matching for better recommendations',
        priority: 'high',
      ),
    ),
    _IntelligenceRule(
      trigger: 'playlist',
      companion: 'mood',
      proposal: ModuleProposal(
        moduleName: 'mood_engine.dart',
        suggestedPath: 'lib/core_engine/intelligence/mood_engine.dart',
        reason: 'Playlist detected — Mood Detection missing',
        benefit: 'Auto-adapt playlists based on listening mood signals',
        priority: 'medium',
      ),
    ),
    _IntelligenceRule(
      trigger: 'workflow',
      companion: 'resource_manager',
      proposal: ModuleProposal(
        moduleName: 'resource_manager.dart',
        suggestedPath: 'lib/core_engine/resources/resource_manager.dart',
        reason: 'Workflows detected — ResourceManager missing',
        benefit: 'Prevent battery drain, block heavy tasks during audio playback',
        priority: 'critical',
      ),
    ),
    _IntelligenceRule(
      trigger: 'workflow',
      companion: 'workflow_scheduler',
      proposal: ModuleProposal(
        moduleName: 'workflow_scheduler.dart',
        suggestedPath: 'lib/core_engine/scheduler/workflow_scheduler.dart',
        reason: 'Workflows detected — Scheduler missing',
        benefit: 'Priority-based execution, deferred queue, resource-aware dispatch',
        priority: 'critical',
      ),
    ),
    _IntelligenceRule(
      trigger: 'database',
      companion: 'prefs_manager',
      proposal: ModuleProposal(
        moduleName: 'prefs_manager.dart',
        suggestedPath: 'lib/core_engine/storage/prefs_manager.dart',
        reason: 'SQLite found — SharedPreferences layer missing',
        benefit: 'Lightweight key-value storage for settings and flags',
        priority: 'medium',
      ),
    ),
    _IntelligenceRule(
      trigger: 'service',
      companion: 'initialization_manager',
      proposal: ModuleProposal(
        moduleName: 'initialization_manager.dart',
        suggestedPath: 'lib/core/services/initialization_manager.dart',
        reason: 'Services found — InitializationManager missing',
        benefit: 'Crash-safe sequential service initialization',
        priority: 'high',
      ),
    ),
  ];

  // ── Public API ─────────────────────────────────────────────

  Future<IntelligenceReport> detect(ProjectScanResult scan) async {
    Logger.info('IntelligenceDetector: running intelligence analysis...');

    final allPaths = scan.files.map((f) => f.relativePath.toLowerCase()).toList();
    final proposals = <ModuleProposal>[];

    for (final rule in _intelligenceRules) {
      final triggerExists = allPaths.any((p) => p.contains(rule.trigger));
      final companionExists = allPaths.any((p) => p.contains(rule.companion));
      if (triggerExists && !companionExists) {
        proposals.add(rule.proposal);
      }
    }

    // Deduplicate by module name
    final seen = <String>{};
    final unique = proposals.where((p) => seen.add(p.moduleName)).toList();

    final evolution = await _updateEvolutionState(scan);

    Logger.info(
      'IntelligenceDetector: ${unique.length} module proposal(s) | '
      'next: ${evolution.nextRecommendation}',
    );

    return IntelligenceReport(proposals: unique, evolution: evolution);
  }

  // ── Phase 8 — Evolution Tracker ───────────────────────────

  Future<EvolutionState> _updateEvolutionState(ProjectScanResult scan) async {
    final currentModules = scan.files
        .where((f) => f.relativePath.contains('core_engine'))
        .map((f) => f.relativePath.split('/').last)
        .toList();

    EvolutionState? previous = await _loadState();
    final previousModules = previous?.knownModules ?? [];

    final recentlyAdded = currentModules
        .where((m) => !previousModules.contains(m))
        .toList();

    final nextRecommendation = _recommendNext(currentModules);

    final state = EvolutionState(
      knownModules: currentModules,
      recentlyAdded: recentlyAdded,
      nextRecommendation: nextRecommendation,
      lastUpdated: DateTime.now(),
    );

    await _saveState(state);
    return state;
  }

  String _recommendNext(List<String> modules) {
    final moduleStr = modules.join(' ').toLowerCase();

    if (!moduleStr.contains('cache')) {
      return 'Smart Cache Layer — audio metadata caching for faster re-scans';
    }
    if (!moduleStr.contains('search')) {
      return 'Search Index Engine — full-text search over library';
    }
    if (!moduleStr.contains('equalizer')) {
      return 'Equalizer Preset Engine — adaptive EQ based on music DNA';
    }
    if (!moduleStr.contains('recommendation')) {
      return 'Recommendation Engine — collaborative filtering for playlists';
    }
    return 'Autonomous CTO Layer — roadmap-driven module generation';
  }

  // ── State persistence ─────────────────────────────────────

  Future<EvolutionState?> _loadState() async {
    try {
      final file = File(_stateFile);
      if (!file.existsSync()) return null;
      final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      return EvolutionState(
        knownModules: List<String>.from(json['knownModules'] as List),
        recentlyAdded: [],
        nextRecommendation: json['nextRecommendation'] as String? ?? '',
        lastUpdated: DateTime.parse(json['lastUpdated'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveState(EvolutionState state) async {
    try {
      final file = File(_stateFile);
      final json = {
        'knownModules': state.knownModules,
        'nextRecommendation': state.nextRecommendation,
        'lastUpdated': state.lastUpdated.toIso8601String(),
      };
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(json));
    } catch (e) {
      Logger.warning('IntelligenceDetector: could not save state — $e');
    }
  }
}

/// Private rule definition for intelligence detection.
class _IntelligenceRule {
  final String trigger;
  final String companion;
  final ModuleProposal proposal;

  const _IntelligenceRule({
    required this.trigger,
    required this.companion,
    required this.proposal,
  });
}

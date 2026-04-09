import 'dart:io';
import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../devtools/quickfix_engine.dart';
import '../../utils/logger.dart';

/// Validation result from the safety checker.
class SafetyCheckResult {
  final bool isSafe;
  final List<String> violations;

  const SafetyCheckResult({required this.isSafe, required this.violations});
}

/// Auto Apply Changes Workflow — validates and applies code patches safely.
/// PROTECTION RULES: refuses if pubspec, android/ios config, or mass-delete detected.
///
/// DEVELOPMENT-MODE ONLY.
/// Priority: MEDIUM | Type: BACKGROUND
class AutoApplyChangesWorkflow extends Workflow {
  final String projectPath;
  final bool allowGitStage;
  late final QuickFixEngine _fixEngine;

  /// Files that can NEVER be touched by automation.
  static const _kAbsolutelyProtected = [
    'pubspec.yaml',
    'pubspec.lock',
    'android/',
    'ios/',
    '.env',
  ];

  AutoApplyChangesWorkflow({
    String? projectPath,
    this.allowGitStage = false,
  }) : projectPath = projectPath ?? Directory.current.path {
    _fixEngine = QuickFixEngine(projectPath: this.projectPath);
  }

  @override
  String get name => 'AutoApplyChangesWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.medium;

  @override
  WorkflowType get type => WorkflowType.background;

  @override
  int get maxRetries => 0;

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    switch (event.type) {
      case EventTypes.autoApplyRequested:
        await _applyWithGuards(event);
        break;
    }
  }

  // ── Safety ─────────────────────────────────────────────────

  /// Run all safety checks before applying any patch.
  SafetyCheckResult validateSafety({
    List<String> affectedFiles = const [],
    int deletedFileCount = 0,
  }) {
    final violations = <String>[];

    // Rule 1 — No mass deletions
    if (deletedFileCount > 3) {
      violations.add(
        'Mass deletion detected: $deletedFileCount files would be removed. '
        'Manual review required.',
      );
    }

    // Rule 2 — No protected files
    for (final path in affectedFiles) {
      for (final protected in _kAbsolutelyProtected) {
        if (path.contains(protected)) {
          violations.add('Protected file/path touched: $path');
        }
      }
    }

    // Rule 3 — No modifications to lock files
    if (affectedFiles.any((f) => f.endsWith('.lock'))) {
      violations.add('Lock file modification detected — run pub get manually.');
    }

    if (violations.isNotEmpty) {
      Logger.warning(
        'AutoApplyChangesWorkflow: SAFETY CHECK FAILED — '
        '${violations.length} violation(s)',
      );
      for (final v in violations) {
        Logger.warning('  ↳ $v');
      }
    }

    return SafetyCheckResult(
      isSafe: violations.isEmpty,
      violations: violations,
    );
  }

  // ── Apply pipeline ─────────────────────────────────────────

  Future<void> _applyWithGuards(MudooEvent event) async {
    final affectedFiles =
        (event.payload?['affectedFiles'] as List<dynamic>?)?.cast<String>() ?? [];
    final deletedCount = event.payload?['deletedFileCount'] as int? ?? 0;

    final safety = validateSafety(
      affectedFiles: affectedFiles,
      deletedFileCount: deletedCount,
    );

    if (!safety.isSafe) {
      Logger.warning('AutoApplyChangesWorkflow: BLOCKED — safety violations present');
      return;
    }

    Logger.info('AutoApplyChangesWorkflow: safety check passed — applying changes');

    // Apply dart fix
    final dartFixOk = await _fixEngine.runDartFix();
    if (!dartFixOk) {
      Logger.warning('AutoApplyChangesWorkflow: dart fix failed — aborting format step');
      return;
    }

    // Apply formatter
    await _fixEngine.runFlutterFormat();

    // Optionally stage to git
    if (allowGitStage) {
      await _gitAdd();
    }

    Logger.info('AutoApplyChangesWorkflow: completed successfully');
  }

  Future<void> _gitAdd() async {
    try {
      final result = await Process.run(
        'git',
        ['add', '.'],
        workingDirectory: projectPath,
        runInShell: true,
      );
      if (result.exitCode == 0) {
        Logger.info('AutoApplyChangesWorkflow: git add . succeeded');
      } else {
        Logger.warning('AutoApplyChangesWorkflow: git add failed (exit=${result.exitCode})');
      }
    } catch (e, st) {
      Logger.error('AutoApplyChangesWorkflow: git add error', error: e, stackTrace: st);
    }
  }
}

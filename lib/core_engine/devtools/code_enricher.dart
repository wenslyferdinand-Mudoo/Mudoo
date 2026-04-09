import 'dart:io';
import 'module_analyzer.dart';
import '../../utils/logger.dart';

/// A code patch that can be applied to a Dart file.
class CodePatch {
  final String element;
  final String code;
  final String description;
  final bool requiresImport;
  final String? importLine;

  const CodePatch({
    required this.element,
    required this.code,
    required this.description,
    this.requiresImport = false,
    this.importLine,
  });
}

/// Result of applying enrichment to a file.
class EnrichmentResult {
  final String filePath;
  final List<CodePatch> appliedPatches;
  final List<String> addedImports;
  final bool fileModified;

  const EnrichmentResult({
    required this.filePath,
    required this.appliedPatches,
    required this.addedImports,
    required this.fileModified,
  });

  int get patchCount => appliedPatches.length;
}

/// Code Enricher — generates and applies safe code patches to incomplete modules.
/// SAFETY: only APPENDS code — never deletes or rewrites existing logic.
/// Inserts missing elements just before the final closing brace of the class.
class CodeEnricher {
  // ── Public API ────────────────────────────────────────────

  /// Generate patches for missing elements in [analysis].
  List<CodePatch> generatePatches(ModuleAnalysis analysis) {
    final patches = <CodePatch>[];

    for (final missing in analysis.missingElements) {
      final patch = _patchFor(missing, analysis);
      if (patch != null) patches.add(patch);
    }

    Logger.info(
      'CodeEnricher: generated ${patches.length} patch(es) for ${analysis.fileName}',
    );
    return patches;
  }

  /// Apply [patches] to the Dart file at [filePath].
  /// Reads existing content, inserts patches before last `}`, rewrites file.
  Future<EnrichmentResult> applyPatches({
    required String filePath,
    required List<CodePatch> patches,
  }) async {
    if (patches.isEmpty) {
      return EnrichmentResult(
        filePath: filePath,
        appliedPatches: [],
        addedImports: [],
        fileModified: false,
      );
    }

    final file = File(filePath);
    if (!file.existsSync()) {
      Logger.warning('CodeEnricher: file not found — $filePath');
      return EnrichmentResult(
        filePath: filePath,
        appliedPatches: [],
        addedImports: [],
        fileModified: false,
      );
    }

    var content = await file.readAsString();
    final addedImports = <String>[];

    // 1. Prepend required imports that are missing
    for (final patch in patches) {
      if (patch.requiresImport && patch.importLine != null) {
        if (!content.contains(patch.importLine!)) {
          content = '${patch.importLine!}\n$content';
          addedImports.add(patch.importLine!);
        }
      }
    }

    // 2. Insert patch code before the last closing brace
    final insertionCode = patches
        .map((p) => '\n  // ── Auto-enriched: ${p.element} ──\n${p.code}')
        .join('\n');

    final lastBrace = content.lastIndexOf('}');
    if (lastBrace < 0) {
      Logger.warning(
        'CodeEnricher: no closing brace found in $filePath — skipping',
      );
      return EnrichmentResult(
        filePath: filePath,
        appliedPatches: [],
        addedImports: [],
        fileModified: false,
      );
    }

    content = '${content.substring(0, lastBrace)}$insertionCode\n}\n';

    await file.writeAsString(content);
    Logger.info(
      'CodeEnricher: applied ${patches.length} patch(es) to ${filePath.split(RegExp(r"[/\\]")).last}',
    );

    return EnrichmentResult(
      filePath: filePath,
      appliedPatches: patches,
      addedImports: addedImports,
      fileModified: true,
    );
  }

  // ── Patch generators ──────────────────────────────────────

  CodePatch? _patchFor(String element, ModuleAnalysis analysis) {
    final className = analysis.primaryClassName ?? 'This';

    switch (element) {
      case 'logging':
        return CodePatch(
          element: 'logging',
          description: 'Structured logger field',
          requiresImport: true,
          importLine: "import '../../utils/logger.dart';",
          code: _loggingPatch(className),
        );
      case 'error_handling':
        return CodePatch(
          element: 'error_handling',
          description: 'Error handling pattern',
          code: _errorHandlingPatch(className),
        );
      case 'lifecycle_methods':
        return CodePatch(
          element: 'lifecycle_methods',
          description: 'Initialize and dispose lifecycle',
          code: _lifecyclePatch(className),
        );
      case 'dependency_injection':
        return CodePatch(
          element: 'dependency_injection',
          description: 'Constructor DI comment placeholder',
          code: _diPatch(className),
        );
      case 'documentation':
        return null; // documentation is added at class level, not appended
      case 'extends_workflow':
        return null; // structural — must be fixed manually, too risky to auto-apply
      default:
        return null;
    }
  }

  String _loggingPatch(String className) =>
      '''
  void _logInfo(String message) {
    Logger.info('$className: \$message');
  }

  void _logError(String message, Object error, StackTrace stackTrace) {
    Logger.error('$className: \$message', error: error, stackTrace: stackTrace);
  }''';

  String _errorHandlingPatch(String className) =>
      '''
  /// Safe execution wrapper with error handling.
  Future<T?> _safeExecute<T>(
    String operation,
    Future<T> Function() fn,
  ) async {
    try {
      return await fn();
    } catch (e, st) {
      Logger.error('$className: \$operation failed', error: e, stackTrace: st);
      return null;
    }
  }''';

  String _lifecyclePatch(String className) =>
      '''
  /// Initialize $className resources and dependencies.
  Future<void> initialize() async {
    Logger.info('$className: initialized');
  }

  /// Release $className resources.
  Future<void> dispose() async {
    Logger.info('$className: disposed');
  }''';

  String _diPatch(String className) => '''
  // TODO: Add constructor with required dependencies
  // Example:
  // $className({required YourDependency dep}) : _dep = dep;''';
}

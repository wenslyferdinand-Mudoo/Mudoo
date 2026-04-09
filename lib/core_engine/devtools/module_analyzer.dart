// cspell:disable
import 'dart:io';
import '../../utils/logger.dart';

/// The inferred type/role of a Dart module.
enum ModuleType {
  workflow,
  service,
  repository,
  controller,
  engine,
  manager,
  widget,
  plugin,
  model,
  unknown,
}

/// Result of analyzing a single Dart file.
class ModuleAnalysis {
  final String filePath;
  final String fileName;
  final ModuleType type;
  final String? primaryClassName;
  final bool hasLogging;
  final bool hasErrorHandling;
  final bool hasLifecycle;
  final bool hasDependencyInjection;
  final bool hasDocumentation;
  final bool hasExtendsOrImplements;
  final bool isAbstract;
  final List<String> detectedImports;
  final List<String> missingElements;
  final double completenessScore; // 0.0–1.0

  const ModuleAnalysis({
    required this.filePath,
    required this.fileName,
    required this.type,
    this.primaryClassName,
    required this.hasLogging,
    required this.hasErrorHandling,
    required this.hasLifecycle,
    required this.hasDependencyInjection,
    required this.hasDocumentation,
    required this.hasExtendsOrImplements,
    required this.isAbstract,
    required this.detectedImports,
    required this.missingElements,
    required this.completenessScore,
  });

  bool get isProductionReady => completenessScore >= 0.85;
  String get readinessLabel {
    if (completenessScore >= 0.85) return 'HIGH';
    if (completenessScore >= 0.60) return 'MEDIUM';
    return 'LOW';
  }
}

/// Module Analyzer — performs text-based structural analysis of Dart files.
/// Detects class structure, logging, error handling, lifecycle, DI, and docs.
/// No external AST parser required — uses regex + heuristic matching.
class ModuleAnalyzer {
  // ── Classification patterns ───────────────────────────────

  static final _classPattern = RegExp(
    r'(?:abstract\s+)?class\s+(\w+)',
    caseSensitive: true,
  );
  static final _extendsPattern = RegExp(r'\bextends\b|\bimplements\b');
  static final _abstractPattern = RegExp(r'\babstract\s+class\b');
  static final _loggerPattern = RegExp(r'Logger\.|MudooLogger|log\.');
  static final _tryCatchPattern = RegExp(r'\btry\s*\{');
  static final _initializePattern = RegExp(
    r'Future<void>\s+initialize\s*\(|void\s+initialize\s*\(',
  );
  static final _disposePattern = RegExp(
    r'Future<void>\s+dispose\s*\(|void\s+dispose\s*\(',
  );
  static final _constructorDiPattern = RegExp(
    r'\{\s*required\s+\w+\s+\w+|\{\s*\w+\?\s+\w+',
  );
  static final _docCommentPattern = RegExp(r'^\s*///', multiLine: true);

  // ── Public API ────────────────────────────────────────────

  /// Analyse a Dart file at [filePath] and return a full [ModuleAnalysis].
  Future<ModuleAnalysis> analyze(String filePath) async {
    final file = File(filePath);
    if (!file.existsSync()) {
      Logger.warning('ModuleAnalyzer: file not found — $filePath');
      return _emptyAnalysis(filePath);
    }

    final content = await file.readAsString();
    return analyzeContent(filePath: filePath, content: content);
  }

  /// Analyse raw Dart [content] without file I/O.
  ModuleAnalysis analyzeContent({
    required String filePath,
    required String content,
  }) {
    final fileName = filePath.split(RegExp(r'[/\\]')).last;
    final type = _inferType(fileName, content);
    final primaryClass = _extractPrimaryClass(content);
    final hasLogging = _loggerPattern.hasMatch(content);
    final hasErrorHandling = _tryCatchPattern.hasMatch(content);
    final hasInit = _initializePattern.hasMatch(content);
    final hasDispose = _disposePattern.hasMatch(content);
    final hasLifecycle = hasInit || hasDispose;
    final hasDI = _constructorDiPattern.hasMatch(content);
    final hasDocs = _docCommentPattern.hasMatch(content);
    final hasExtends = _extendsPattern.hasMatch(content);
    final isAbstract = _abstractPattern.hasMatch(content);
    final imports = _extractImports(content);
    final missing = _computeMissing(
      type: type,
      hasLogging: hasLogging,
      hasErrorHandling: hasErrorHandling,
      hasLifecycle: hasLifecycle,
      hasDI: hasDI,
      hasDocs: hasDocs,
      hasExtends: hasExtends,
    );
    final score = _computeScore(missing, type);

    Logger.debug(
      'ModuleAnalyzer: $fileName → type=${type.name}, '
      'score=${(score * 100).toStringAsFixed(0)}%, '
      'missing=${missing.length}',
    );

    return ModuleAnalysis(
      filePath: filePath,
      fileName: fileName,
      type: type,
      primaryClassName: primaryClass,
      hasLogging: hasLogging,
      hasErrorHandling: hasErrorHandling,
      hasLifecycle: hasLifecycle,
      hasDependencyInjection: hasDI,
      hasDocumentation: hasDocs,
      hasExtendsOrImplements: hasExtends,
      isAbstract: isAbstract,
      detectedImports: imports,
      missingElements: missing,
      completenessScore: score,
    );
  }

  // ── Private helpers ───────────────────────────────────────

  ModuleType _inferType(String fileName, String content) {
    final lower = fileName.toLowerCase();
    if (lower.contains('workflow')) return ModuleType.workflow;
    if (lower.contains('service')) return ModuleType.service;
    if (lower.contains('repository') || lower.contains('_repo')) {
      return ModuleType.repository;
    }
    if (lower.contains('controller')) return ModuleType.controller;
    if (lower.contains('engine')) return ModuleType.engine;
    if (lower.contains('manager')) return ModuleType.manager;
    if (lower.contains('widget') ||
        lower.contains('screen') ||
        lower.contains('page')) {
      return ModuleType.widget;
    }
    if (lower.contains('plugin') || lower.contains('bridge')) {
      return ModuleType.plugin;
    }
    if (lower.contains('model') ||
        lower.contains('_dto') ||
        lower.contains('entity')) {
      return ModuleType.model;
    }
    // Content-based fallback
    if (content.contains('extends Workflow')) return ModuleType.workflow;
    if (content.contains('StatelessWidget') ||
        content.contains('StatefulWidget')) {
      return ModuleType.widget;
    }
    return ModuleType.unknown;
  }

  String? _extractPrimaryClass(String content) {
    final match = _classPattern.firstMatch(content);
    return match?.group(1);
  }

  List<String> _extractImports(String content) {
    final importPattern = RegExp(r"import\s+'([^']+)'");
    return importPattern.allMatches(content).map((m) => m.group(1)!).toList();
  }

  List<String> _computeMissing({
    required ModuleType type,
    required bool hasLogging,
    required bool hasErrorHandling,
    required bool hasLifecycle,
    required bool hasDI,
    required bool hasDocs,
    required bool hasExtends,
  }) {
    final missing = <String>[];

    if (!hasDocs) missing.add('documentation');
    if (!hasLogging) missing.add('logging');
    if (!hasErrorHandling) missing.add('error_handling');

    switch (type) {
      case ModuleType.workflow:
        if (!hasExtends) missing.add('extends_workflow');
        break;
      case ModuleType.service:
      case ModuleType.engine:
      case ModuleType.manager:
        if (!hasLifecycle) missing.add('lifecycle_methods');
        if (!hasDI) missing.add('dependency_injection');
        break;
      case ModuleType.repository:
        if (!hasDI) missing.add('dependency_injection');
        break;
      default:
        break;
    }

    return missing;
  }

  double _computeScore(List<String> missing, ModuleType type) {
    const weights = {
      'documentation': 0.10,
      'logging': 0.15,
      'error_handling': 0.20,
      'lifecycle_methods': 0.20,
      'dependency_injection': 0.15,
      'extends_workflow': 0.20,
    };

    double penalty = 0.0;
    for (final element in missing) {
      penalty += weights[element] ?? 0.05;
    }
    return (1.0 - penalty).clamp(0.0, 1.0);
  }

  ModuleAnalysis _emptyAnalysis(String filePath) {
    final fileName = filePath.split(RegExp(r'[/\\]')).last;
    return ModuleAnalysis(
      filePath: filePath,
      fileName: fileName,
      type: ModuleType.unknown,
      hasLogging: false,
      hasErrorHandling: false,
      hasLifecycle: false,
      hasDependencyInjection: false,
      hasDocumentation: false,
      hasExtendsOrImplements: false,
      isAbstract: false,
      detectedImports: [],
      missingElements: ['file_not_found'],
      completenessScore: 0.0,
    );
  }
}

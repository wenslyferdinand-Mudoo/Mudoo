import 'dart:io';
import 'module_analyzer.dart';
import '../../utils/logger.dart';

/// A dependency proposal for a missing package.
class DependencyProposal {
  final String packageName;
  final String reason;
  final String suggestedVersion;
  final bool isDev; // true = dev_dependencies

  const DependencyProposal({
    required this.packageName,
    required this.reason,
    required this.suggestedVersion,
    this.isDev = false,
  });

  String get pubspecLine => '  $packageName: $suggestedVersion';

  @override
  String toString() =>
      '${isDev ? "[dev]" : "[dep]"} $packageName: $suggestedVersion — $reason';
}

/// Dependency Resolver — inspects pubspec.yaml to detect missing packages
/// and generates safe proposals. NEVER modifies pubspec automatically.
class DependencyResolver {
  final String projectPath;

  DependencyResolver({required this.projectPath});

  String get _pubspecPath => '$projectPath/pubspec.yaml';

  // ── Known dependency mappings ──────────────────────────────

  /// Maps import patterns to required package names.
  static const Map<String, String> _importToPackage = {
    'package:just_audio/': 'just_audio',
    'package:audio_service/': 'audio_service',
    'package:hive/': 'hive',
    'package:hive_flutter/': 'hive_flutter',
    'package:sqflite/': 'sqflite',
    'package:path_provider/': 'path_provider',
    'package:riverpod/': 'riverpod',
    'package:flutter_riverpod/': 'flutter_riverpod',
    'package:shared_preferences/': 'shared_preferences',
    'package:permission_handler/': 'permission_handler',
    'package:workmanager/': 'workmanager',
    'package:device_info_plus/': 'device_info_plus',
    'package:battery_plus/': 'battery_plus',
    'package:yaml/': 'yaml',
  };

  static const Map<String, String> _packageVersions = {
    'just_audio': '^0.9.36',
    'audio_service': '^0.18.12',
    'hive': '^2.2.3',
    'hive_flutter': '^1.1.0',
    'sqflite': '^2.3.2',
    'path_provider': '^2.1.3',
    'riverpod': '^2.5.1',
    'flutter_riverpod': '^2.5.1',
    'shared_preferences': '^2.3.2',
    'permission_handler': '^11.3.1',
    'workmanager': '^0.5.2',
    'device_info_plus': '^10.1.0',
    'battery_plus': '^6.0.1',
    'yaml': '^3.1.2',
  };

  // ── Resolution ─────────────────────────────────────────────

  /// Read current dependencies from pubspec.yaml using line-by-line parsing.
  /// Avoids the `yaml` package to stay within direct-dependency rules.
  Future<Set<String>> getInstalledPackages() async {
    final file = File(_pubspecPath);
    if (!file.existsSync()) return {};

    try {
      final lines = await file.readAsLines();
      final packages = <String>{};
      bool inDepsSection = false;

      // Package name pattern: 2-space-indented key followed by colon
      final pkgPattern = RegExp(r'^  (\w[\w_-]+)\s*:');
      final sectionPattern = RegExp(r'^(\w+):');

      for (final line in lines) {
        // Detect section headers (no leading spaces)
        final sectionMatch = sectionPattern.firstMatch(line);
        if (sectionMatch != null) {
          final section = sectionMatch.group(1)!;
          inDepsSection =
              section == 'dependencies' || section == 'dev_dependencies';
          continue;
        }
        if (!inDepsSection) continue;

        // Collect 2-space-indented package entries
        final pkgMatch = pkgPattern.firstMatch(line);
        if (pkgMatch != null) {
          packages.add(pkgMatch.group(1)!);
        }
      }

      Logger.debug(
        'DependencyResolver: found ${packages.length} package(s) in pubspec',
      );
      return packages;
    } catch (e, st) {
      Logger.error(
        'DependencyResolver: failed to parse pubspec.yaml',
        error: e,
        stackTrace: st,
      );
      return {};
    }
  }

  /// Resolve missing dependencies for a [ModuleAnalysis].
  Future<List<DependencyProposal>> resolve(ModuleAnalysis analysis) async {
    final installed = await getInstalledPackages();
    final proposals = <DependencyProposal>[];

    for (final import in analysis.detectedImports) {
      for (final entry in _importToPackage.entries) {
        if (import.startsWith(entry.key)) {
          final pkg = entry.value;
          if (!installed.contains(pkg)) {
            proposals.add(
              DependencyProposal(
                packageName: pkg,
                reason: 'Used in ${analysis.fileName} (import: $import)',
                suggestedVersion: _packageVersions[pkg] ?? '^1.0.0',
              ),
            );
          }
        }
      }
    }

    // De-duplicate
    final seen = <String>{};
    final unique = proposals.where((p) => seen.add(p.packageName)).toList();

    if (unique.isNotEmpty) {
      Logger.info(
        'DependencyResolver: ${unique.length} missing package(s) detected: '
        '${unique.map((p) => p.packageName).join(", ")}',
      );
    }

    return unique;
  }

  /// Build a pubspec.yaml addition snippet (for display in reports).
  String buildPubspecSnippet(List<DependencyProposal> proposals) {
    if (proposals.isEmpty) return '';
    final deps = proposals.where((p) => !p.isDev).toList();
    final devDeps = proposals.where((p) => p.isDev).toList();
    final sb = StringBuffer();

    if (deps.isNotEmpty) {
      sb.writeln('# Add to dependencies:');
      for (final p in deps) {
        sb.writeln(p.pubspecLine);
      }
    }
    if (devDeps.isNotEmpty) {
      sb.writeln('# Add to dev_dependencies:');
      for (final p in devDeps) {
        sb.writeln(p.pubspecLine);
      }
    }
    return sb.toString();
  }
}

// cspell:disable
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'migration_coordinator.dart';
import 'backup_restore_service.dart';
import '../logger.dart';

/// ============================================================
/// MIGRATION DIAGNOSTICS - Tool for pre-migration analysis
/// ============================================================
/// Provides diagnostic information and tools for database consolidation.
/// 
/// Usage:
/// - Run this before migration to audit current state
/// - Run after migration to verify integrity
/// - Use to create manual backups before major changes
class MigrationDiagnostics {
  static final MigrationDiagnostics _instance = MigrationDiagnostics._internal();
  factory MigrationDiagnostics() => _instance;
  MigrationDiagnostics._internal();

  final BackupRestoreService _backupService = BackupRestoreService();
  final MigrationCoordinator _coordinator = MigrationCoordinator();

  /// Generate a pre-migration diagnostic report
  Future<MigrationDiagnosticReport> generatePreMigrationReport() async {
    Logger.info('Generating pre-migration diagnostic report...');

    final report = MigrationDiagnosticReport(
      timestamp: DateTime.now(),
      databases: await _auditDatabases(),
      preferences: await _auditPreferences(),
      hive: await _auditHive(),
      recommendations: _generateRecommendations(),
    );

    Logger.info('Pre-migration diagnostic report generated');
    return report;
  }

  /// Audit all SQLite databases
  Future<Map<String, DatabaseAudit>> _auditDatabases() async {
    final audits = <String, DatabaseAudit>{};

    // Audit MudooDatabase
    try {
      final mudooLibraryAudit = await _auditSingleDatabase('mudoo_library.db', useDocumentsPath: true);
      audits['mudoo_library.db'] = mudooLibraryAudit;
    } catch (e) {
      Logger.error('Failed to audit mudoo_library.db: $e');
    }

    // Audit DatabaseService legacy
    try {
      final mudooLegacyAudit = await _auditSingleDatabase('mudoo.db', useDocumentsPath: true);
      audits['mudoo.db (legacy)'] = mudooLegacyAudit;
    } catch (e) {
      Logger.warning('DatabaseService legacy not found or inaccessible: $e');
    }

    // Audit SQLiteHelper
    try {
      final mudooSqliteHelperAudit = await _auditSingleDatabase('mudoo.db', useDatabasesPath: true);
      audits['mudoo.db (SQLiteHelper)'] = mudooSqliteHelperAudit;
    } catch (e) {
      Logger.warning('SQLiteHelper database not found or inaccessible: $e');
    }

    // Audit MediaIndex
    try {
      final mediaIndexAudit = await _auditSingleDatabase('mudoo_media_index.db', useDatabasesPath: true);
      audits['mudoo_media_index.db'] = mediaIndexAudit;
    } catch (e) {
      Logger.warning('MediaIndex database not found or inaccessible: $e');
    }

    return audits;
  }

  /// Audit a single database
  Future<DatabaseAudit> _auditSingleDatabase(String dbName, {required bool useDocumentsPath}) async {
    final Directory basePath = useDocumentsPath 
        ? await getApplicationDocumentsDirectory()
        : Directory(await getDatabasesPath());
    
    final dbPath = p.join(basePath.path, dbName);
    
    final db = await openDatabase(dbPath);
    
    // Get table list
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"
    );
    
    // Get row counts for each table
    final tableCounts = <String, int>{};
    for (final table in tables) {
      final tableName = table['name'] as String;
      final result = await db.rawQuery('SELECT COUNT(*) as cnt FROM $tableName');
      tableCounts[tableName] = result.first['cnt'] as int;
    }
    
    // Get database size
    final dbFile = File(dbPath);
    final size = await dbFile.length();
    
    // Get database version
    final version = await db.getVersion();
    
    await db.close();
    
    return DatabaseAudit(
      dbName: dbName,
      path: dbPath,
      version: version,
      sizeBytes: size,
      tables: tableCounts.keys.toList(),
      tableCounts: tableCounts,
      exists: true,
    );
  }

  /// Audit SharedPreferences
  Future<PreferencesAudit> _auditPreferences() async {
    try {
      final prefs = await _getSharedPreferences();
      final allKeys = prefs.getKeys();
      
      final categorized = <String, List<String>>{
        'mudoo_play_stats': [],
        'mudoo_recent_tracks': [],
        'db_pref_': [],
        'db_user_profile': [],
        'other': [],
      };
      
      for (final key in allKeys) {
        if (key == 'mudoo_play_stats') {
          categorized['mudoo_play_stats']!.add(key);
        } else if (key == 'mudoo_recent_tracks') {
          categorized['mudoo_recent_tracks']!.add(key);
        } else if (key.startsWith('db_pref_')) {
          categorized['db_pref_']!.add(key);
        } else if (key == 'db_user_profile') {
          categorized['db_user_profile']!.add(key);
        } else {
          categorized['other']!.add(key);
        }
      }
      
      return PreferencesAudit(
        totalKeys: allKeys.length,
        categorized: categorized,
      );
    } catch (e) {
      Logger.error('Failed to audit SharedPreferences: $e');
      return PreferencesAudit(totalKeys: 0, categorized: {});
    }
  }

  /// Audit Hive boxes
  Future<HiveAudit> _auditHive() async {
    try {
      // Try to get Hive boxes
      final boxNames = ['favorites', 'history', 'preferences', 'stats', 'cache'];
      final boxCounts = <String, int>{};
      
      for (final boxName in boxNames) {
        try {
          final box = await _getHiveBox(boxName);
          if (box != null) {
            boxCounts[boxName] = box.length;
          }
        } catch (e) {
          Logger.debug('Hive box $boxName not accessible: $e');
        }
      }
      
      return HiveAudit(
        boxes: boxCounts.keys.toList(),
        boxCounts: boxCounts,
      );
    } catch (e) {
      Logger.error('Failed to audit Hive: $e');
      return HiveAudit(boxes: [], boxCounts: {});
    }
  }

  /// Generate recommendations based on audit
  List<String> _generateRecommendations() {
    final recommendations = <String>[];
    
    // Add recommendations based on audit results
    recommendations.add('Ensure all backups are created before starting migration');
    recommendations.add('Test restore process on a test device first');
    recommendations.add('Keep pre-migration backup for at least 30 days');
    recommendations.add('Monitor application behavior for 7 days after migration');
    
    return recommendations;
  }

  /// Create a manual pre-migration backup
  Future<ManualBackupResult> createManualBackup() async {
    Logger.info('Creating manual pre-migration backup...');
    
    final backups = <String>{};
    final errors = <String>[];

    // Backup MudooDatabase
    try {
      final backup = await _backupService.backupSQLite('mudoo_library.db');
      backups.add(backup);
      Logger.info('Backed up: mudoo_library.db');
    } catch (e) {
      errors.add('mudoo_library.db: $e');
    }

    // Backup DatabaseService legacy
    try {
      final backup = await _backupService.backupSQLite('mudoo.db');
      backups.add(backup);
      Logger.info('Backed up: mudoo.db (legacy)');
    } catch (e) {
      errors.add('mudoo.db (legacy): $e');
    }

    // Backup SQLiteHelper
    try {
      final backup = await _backupService.backupSQLite('mudoo.db', useDatabasesPath: true);
      backups.add(backup);
      Logger.info('Backed up: mudoo.db (SQLiteHelper)');
    } catch (e) {
      errors.add('mudoo.db (SQLiteHelper): $e');
    }

    // Backup MediaIndex
    try {
      final backup = await _backupService.backupSQLite('mudoo_media_index.db', useDatabasesPath: true);
      backups.add(backup);
      Logger.info('Backed up: mudoo_media_index.db');
    } catch (e) {
      errors.add('mudoo_media_index.db: $e');
    }

    // Backup SharedPreferences
    try {
      final backup = await _backupService.backupSharedPreferences();
      backups.add(backup);
      Logger.info('Backed up: SharedPreferences');
    } catch (e) {
      errors.add('SharedPreferences: $e');
    }

    // Backup Hive
    try {
      final backup = await _backupService.backupHiveBoxes();
      backups.add(backup);
      Logger.info('Backed up: Hive boxes');
    } catch (e) {
      errors.add('Hive: $e');
    }

    final result = ManualBackupResult(
      success: errors.isEmpty,
      backupCount: backups.length,
      backupPaths: backups.toList(),
      errors: errors,
      timestamp: DateTime.now(),
    );

    if (result.success) {
      Logger.info('Manual backup completed successfully: ${result.backupCount} files');
    } else {
      Logger.error('Manual backup completed with ${errors.length} errors');
    }

    return result;
  }

  /// Helper methods (platform-specific)
  Future<Directory> _getDocumentsDirectory() async {
    // Use path_provider
    final pathProvider = PathProvider();
    // This is a placeholder - actual implementation would use path_provider
    throw UnimplementedError('Use path_provider in production');
  }

  Future<String> _getDatabasesDirectory() async {
    // Use sqflite getDatabasesPath
    return await getDatabasesPath();
  }

  Future<dynamic> _getSharedPreferences() async {
    return await SharedPreferences.getInstance();
  }

  Future<dynamic> _getHiveBox(String boxName) async {
    // Try to get Hive box dynamically
    return null; // Placeholder
  }
}

/// Database audit information
class DatabaseAudit {
  final String dbName;
  final String path;
  final int version;
  final int sizeBytes;
  final List<String> tables;
  final Map<String, int> tableCounts;
  final bool exists;

  DatabaseAudit({
    required this.dbName,
    required this.path,
    required this.version,
    required this.sizeBytes,
    required this.tables,
    required this.tableCounts,
    required this.exists,
  });

  String get formattedSize {
    final kb = sizeBytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(2)} KB';
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(2)} MB';
  }

  Map<String, dynamic> toJson() => {
    'dbName': dbName,
    'path': path,
    'version': version,
    'sizeBytes': sizeBytes,
    'formattedSize': formattedSize,
    'tables': tables,
    'tableCounts': tableCounts,
    'exists': exists,
  };
}

/// Preferences audit information
class PreferencesAudit {
  final int totalKeys;
  final Map<String, List<String>> categorized;

  PreferencesAudit({
    required this.totalKeys,
    required this.categorized,
  });

  Map<String, dynamic> toJson() => {
    'totalKeys': totalKeys,
    'categorized': categorized,
  };
}

/// Hive audit information
class HiveAudit {
  final List<String> boxes;
  final Map<String, int> boxCounts;

  HiveAudit({
    required this.boxes,
    required this.boxCounts,
  });

  Map<String, dynamic> toJson() => {
    'boxes': boxes,
    'boxCounts': boxCounts,
  };
}

/// Complete diagnostic report
class MigrationDiagnosticReport {
  final DateTime timestamp;
  final Map<String, DatabaseAudit> databases;
  final PreferencesAudit preferences;
  final HiveAudit hive;
  final List<String> recommendations;

  MigrationDiagnosticReport({
    required this.timestamp,
    required this.databases,
    required this.preferences,
    required this.hive,
    required this.recommendations,
  });

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'databases': databases.map((k, v) => MapEntry(k, v.toJson())),
    'preferences': preferences.toJson(),
    'hive': hive.toJson(),
    'recommendations': recommendations,
  };

  @override
  String toString() => '''
Migration Diagnostic Report
==========================
Timestamp: ${timestamp.toIso8601String()}

Databases:
${databases.entries.map((e) => '  ${e.key}: ${e.value.formattedSize}, ${e.value.tables.length} tables').join('\n')}

Preferences:
  Total keys: ${preferences.totalKeys}
  PlayHistoryService: ${preferences.categorized['mudoo_play_stats']?.length ?? 0}
  Recent tracks: ${preferences.categorized['mudoo_recent_tracks']?.length ?? 0}
  DB preferences: ${preferences.categorized['db_pref_']?.length ?? 0}

Hive:
  Boxes: ${hive.boxes.length}
  Box counts: ${hive.boxCounts}

Recommendations:
${recommendations.map((r) => '  - $r').join('\n')}
''';
}

/// Manual backup result
class ManualBackupResult {
  final bool success;
  final int backupCount;
  final List<String> backupPaths;
  final List<String> errors;
  final DateTime timestamp;

  ManualBackupResult({
    required this.success,
    required this.backupCount,
    required this.backupPaths,
    required this.errors,
    required this.timestamp,
  });

  @override
  String toString() => '''
Manual Backup Result
====================
Success: $success
Backups created: $backupCount
Errors: ${errors.length}
Timestamp: ${timestamp.toIso8601String()}

Backup paths:
${backupPaths.map((p) => '  - $p').join('\n')}

Errors:
${errors.map((e) => '  - $e').join('\n')}
''';
}

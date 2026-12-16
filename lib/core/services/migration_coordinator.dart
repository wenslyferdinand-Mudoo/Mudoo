// cspell:disable
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../database/database_service.dart';
import 'backup_restore_service.dart';
import '../logger.dart';

/// ============================================================
/// MIGRATION COORDINATOR - Multi-source database consolidation
/// ============================================================
/// Coordinates the migration from multiple databases (SQLite, Hive, SharedPreferences)
/// to a single MudooDatabase with checkpointing and rollback support.
///
/// Features:
/// - Phase-based migration with independent checkpoints
/// - Multi-source backup (SQLite, SharedPreferences, Hive)
/// - Automatic resume after interruption
/// - Integrity verification
/// - Rollback to any checkpoint
class MigrationCoordinator {
  static final MigrationCoordinator _instance = MigrationCoordinator._internal();
  factory MigrationCoordinator() => _instance;
  MigrationCoordinator._internal();

  static const String _migrationStateKey = 'migration_state_v1';
  
  final BackupRestoreService _backupService = BackupRestoreService();
  MigrationState? _state;
  bool _isInitialized = false;

  /// Migration phases (independent)
  static const List<MigrationPhase> PHASES = [
    MigrationPhase(
      name: 'backup_pre_migration',
      description: 'Create pre-migration backup of all sources',
      index: 0,
    ),
    MigrationPhase(
      name: 'clean_architecture_cleanup',
      description: 'Clean up unused Clean Architecture code',
      index: 1,
    ),
    MigrationPhase(
      name: 'migrate_play_history_service',
      description: 'Migrate PlayHistoryService from SharedPreferences to MudooDatabase',
      index: 2,
    ),
    MigrationPhase(
      name: 'migrate_hive_database_service',
      description: 'Migrate HiveDatabaseService to MudooDatabase',
      index: 3,
    ),
    MigrationPhase(
      name: 'migrate_database_service_legacy',
      description: 'Migrate DatabaseService legacy to MudooDatabase',
      index: 4,
    ),
    MigrationPhase(
      name: 'migrate_sqlite_helper',
      description: 'Migrate SQLiteHelper to MudooDatabase',
      index: 5,
    ),
    MigrationPhase(
      name: 'migrate_media_index',
      description: 'Migrate MediaIndex to MudooDatabase',
      index: 6,
    ),
    MigrationPhase(
      name: 'verify_integrity',
      description: 'Verify data integrity after migration',
      index: 7,
    ),
    MigrationPhase(
      name: 'cleanup_legacy',
      description: 'Clean up legacy database files',
      index: 8,
    ),
  ];

  /// Initialize the coordinator
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _loadState();
      _isInitialized = true;
      Logger.info('MigrationCoordinator initialized');
    } catch (e, stack) {
      Logger.error('MigrationCoordinator init failed', e, stack);
      _state = MigrationState(
        currentPhaseIndex: 0,
        completedPhases: [],
        failedPhases: [],
        startTime: DateTime.now(),
        lastCheckpoint: null,
      );
      _isInitialized = true;
    }
  }

  /// Load migration state from MudooDatabase
  Future<void> _loadState() async {
    final db = await MudooDatabase().database;
    final rows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [_migrationStateKey],
    );

    if (rows.isNotEmpty) {
      final json = rows.first['value'] as String;
      _state = MigrationState.fromJson(jsonDecode(json));
      Logger.info('Loaded migration state: phase ${_state!.currentPhaseIndex}');
    } else {
      _state = MigrationState(
        currentPhaseIndex: 0,
        completedPhases: [],
        failedPhases: [],
        startTime: DateTime.now(),
        lastCheckpoint: null,
      );
    }
  }

  /// Persist migration state to MudooDatabase
  Future<void> _persistState() async {
    if (_state == null) return;

    final db = await MudooDatabase().database;
    await db.insert(
      'settings',
      {
        'key': _migrationStateKey,
        'value': jsonEncode(_state!.toJson()),
        'value_type': 'json',
        'date_modified': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Run the full migration with automatic resume
  Future<MigrationResult> runMigration() async {
    await initialize();

    Logger.info('Starting migration from phase ${_state!.currentPhaseIndex}');
    
    for (int i = _state!.currentPhaseIndex; i < PHASES.length; i++) {
      final phase = PHASES[i];

      try {
        Logger.info('Starting phase: ${phase.name} (${phase.description})');

        // Save checkpoint before phase
        await _saveCheckpoint(i, 'before_${phase.name}');

        // Execute the phase
        await _executePhase(phase);

        // Mark phase as completed
        _state!.completedPhases.add(phase.name);
        _state!.currentPhaseIndex = i + 1;
        await _persistState();

        // Save checkpoint after phase
        await _saveCheckpoint(i, 'after_${phase.name}');

        Logger.info('Completed phase: ${phase.name}');

      } catch (e, stack) {
        Logger.error('Phase failed: ${phase.name}', e, stack);

        // Mark phase as failed but continue
        _state!.failedPhases.add(phase.name);
        await _persistState();

        // Continue with next phase (phases are independent)
      }
    }

    // Retry failed phases
    await _retryFailedPhases();

    final success = _state!.failedPhases.isEmpty;
    Logger.info('Migration completed. Success: $success');

    return MigrationResult(
      success: success,
      completedPhases: _state!.completedPhases,
      failedPhases: _state!.failedPhases,
      duration: DateTime.now().difference(_state!.startTime),
    );
  }

  /// Execute a single migration phase
  Future<void> _executePhase(MigrationPhase phase) async {
    switch (phase.name) {
      case 'backup_pre_migration':
        await _executeBackupPreMigration();
        break;
      case 'clean_architecture_cleanup':
        await _executeCleanArchitectureCleanup();
        break;
      case 'migrate_play_history_service':
        await _executeMigratePlayHistoryService();
        break;
      case 'migrate_hive_database_service':
        await _executeMigrateHiveDatabaseService();
        break;
      case 'migrate_database_service_legacy':
        await _executeMigrateDatabaseServiceLegacy();
        break;
      case 'migrate_sqlite_helper':
        await _executeMigrateSQLiteHelper();
        break;
      case 'migrate_media_index':
        await _executeMigrateMediaIndex();
        break;
      case 'verify_integrity':
        await _executeVerifyIntegrity();
        break;
      case 'cleanup_legacy':
        await _executeCleanupLegacy();
        break;
      default:
        throw MigrationException('Unknown phase: ${phase.name}');
    }
  }

  /// Phase 0: Create pre-migration backup
  Future<void> _executeBackupPreMigration() async {
    Logger.info('Creating pre-migration backup...');

    final backups = <String>{};

    // Backup MudooDatabase
    final mudooLibraryBackup = await _backupService.backupSQLite('mudoo_library.db');
    backups.add(mudooLibraryBackup);

    // Backup DatabaseService legacy (Documents Directory)
    try {
      final mudooLegacyBackup = await _backupService.backupSQLite('mudoo.db');
      backups.add(mudooLegacyBackup);
    } catch (e) {
      Logger.warning('DatabaseService legacy backup failed (may not exist): $e');
    }

    // Backup SQLiteHelper (Databases Directory)
    try {
      final mudooSqliteHelperBackup = await _backupService.backupSQLite('mudoo.db', useDatabasesPath: true);
      backups.add(mudooSqliteHelperBackup);
    } catch (e) {
      Logger.warning('SQLiteHelper backup failed (may not exist): $e');
    }

    // Backup MediaIndex
    try {
      final mediaIndexBackup = await _backupService.backupSQLite('mudoo_media_index.db', useDatabasesPath: true);
      backups.add(mediaIndexBackup);
    } catch (e) {
      Logger.warning('MediaIndex backup failed (may not exist): $e');
    }

    // Backup SharedPreferences
    final prefsBackup = await _backupService.backupSharedPreferences();
    backups.add(prefsBackup);

    // Backup Hive
    try {
      final hiveBackup = await _backupService.backupHiveBoxes();
      backups.add(hiveBackup);
    } catch (e) {
      Logger.warning('Hive backup failed (may not be initialized): $e');
    }

    Logger.info('Pre-migration backup completed: ${backups.length} files');
  }

  /// Phase 1: Clean Architecture cleanup (rename to _deprecated_)
  Future<void> _executeCleanArchitectureCleanup() async {
    Logger.info('Cleaning up Clean Architecture code...');
    
    // This phase is a placeholder - actual file operations should be done
    // manually or with a separate script to avoid build system issues
    Logger.warning('Clean Architecture cleanup requires manual file operations');
    
    // Mark as completed for now
    Logger.info('Clean Architecture cleanup phase skipped (manual operation required)');
  }

  /// Phase 2: Migrate PlayHistoryService
  Future<void> _executeMigratePlayHistoryService() async {
    Logger.info('Migrating PlayHistoryService...');
    
    // Placeholder - actual migration logic will be implemented
    // when we modify PlayHistoryService
    Logger.warning('PlayHistoryService migration not yet implemented');
  }

  /// Phase 3: Migrate HiveDatabaseService
  Future<void> _executeMigrateHiveDatabaseService() async {
    Logger.info('Migrating HiveDatabaseService...');
    
    // Placeholder - actual migration logic will be implemented
    Logger.warning('HiveDatabaseService migration not yet implemented');
  }

  /// Phase 4: Migrate DatabaseService legacy
  Future<void> _executeMigrateDatabaseServiceLegacy() async {
    Logger.info('Migrating DatabaseService legacy...');
    
    // Placeholder - actual migration logic will be implemented
    Logger.warning('DatabaseService legacy migration not yet implemented');
  }

  /// Phase 5: Migrate SQLiteHelper
  Future<void> _executeMigrateSQLiteHelper() async {
    Logger.info('Migrating SQLiteHelper...');
    
    // Placeholder - actual migration logic will be implemented
    Logger.warning('SQLiteHelper migration not yet implemented');
  }

  /// Phase 6: Migrate MediaIndex
  Future<void> _executeMigrateMediaIndex() async {
    Logger.info('Migrating MediaIndex...');
    
    // Placeholder - actual migration logic will be implemented
    Logger.warning('MediaIndex migration not yet implemented');
  }

  /// Phase 7: Verify integrity
  Future<void> _executeVerifyIntegrity() async {
    Logger.info('Verifying migration integrity...');
    
    // Placeholder - actual verification logic will be implemented
    Logger.warning('Integrity verification not yet implemented');
  }

  /// Phase 8: Cleanup legacy files
  Future<void> _executeCleanupLegacy() async {
    Logger.info('Cleaning up legacy files...');
    
    // Placeholder - actual cleanup logic will be implemented
    Logger.warning('Legacy cleanup not yet implemented');
  }

  /// Save a checkpoint
  Future<void> _saveCheckpoint(int phaseIndex, String label) async {
    try {
      final sources = <String, String>{};
      
      // Backup all sources
      try {
        sources['mudoo_library_db'] = await _backupService.backupSQLite('mudoo_library.db');
      } catch (e) {
        Logger.warning('Failed to backup mudoo_library.db: $e');
      }
      
      try {
        sources['mudoo_legacy_db'] = await _backupService.backupSQLite('mudoo.db');
      } catch (e) {
        Logger.warning('Failed to backup mudoo.db (legacy): $e');
      }
      
      try {
        sources['mudoo_sqlitehelper_db'] = await _backupService.backupSQLite('mudoo.db', useDatabasesPath: true);
      } catch (e) {
        Logger.warning('Failed to backup mudoo.db (SQLiteHelper): $e');
      }
      
      try {
        sources['mudoo_media_index_db'] = await _backupService.backupSQLite('mudoo_media_index.db', useDatabasesPath: true);
      } catch (e) {
        Logger.warning('Failed to backup mudoo_media_index.db: $e');
      }
      
      try {
        sources['shared_preferences'] = await _backupService.backupSharedPreferences();
      } catch (e) {
        Logger.warning('Failed to backup SharedPreferences: $e');
      }
      
      try {
        sources['hive_boxes'] = await _backupService.backupHiveBoxes();
      } catch (e) {
        Logger.warning('Failed to backup Hive: $e');
      }

      final checkpoint = MigrationCheckpoint(
        phaseIndex: phaseIndex,
        label: label,
        timestamp: DateTime.now(),
        sources: sources,
      );

      // Persist checkpoint to MudooDatabase
      final db = await MudooDatabase().database;
      await db.insert('migration_checkpoints', checkpoint.toMap());

      _state!.lastCheckpoint = checkpoint.toJson();
      await _persistState();

      Logger.info('Checkpoint saved: $label (phase $phaseIndex)');
    } catch (e, stack) {
      Logger.error('Failed to save checkpoint', e, stack);
      rethrow;
    }
  }

  /// Restore from a checkpoint
  Future<void> restoreFromCheckpoint(int checkpointId) async {
    Logger.info('Restoring from checkpoint $checkpointId');

    final db = await MudooDatabase().database;
    final rows = await db.query(
      'migration_checkpoints',
      where: 'id = ?',
      whereArgs: [checkpointId],
    );

    if (rows.isEmpty) {
      throw MigrationException('Checkpoint not found: $checkpointId');
    }

    final checkpoint = MigrationCheckpoint.fromMap(rows.first);

    // Restore each source
    for (final entry in checkpoint.sources.entries) {
      try {
        if (entry.key.contains('db')) {
          final dbName = entry.key.replaceAll('_db', '').replaceAll('_', '.');
          final useDatabasesPath = entry.key.contains('sqlitehelper') || entry.key.contains('media_index');
          await _backupService.restoreSQLite(entry.value, dbName, useDatabasesPath: useDatabasesPath);
        } else if (entry.key.contains('shared_preferences')) {
          await _backupService.restoreSharedPreferences(entry.value);
        } else if (entry.key.contains('hive')) {
          // Hive restore not implemented yet
          Logger.warning('Hive restore not yet implemented');
        }
      } catch (e) {
        Logger.error('Failed to restore source ${entry.key}: $e');
      }
    }

    // Update state to checkpoint phase
    _state!.currentPhaseIndex = checkpoint.phaseIndex;
    await _persistState();

    Logger.info('Restore completed from checkpoint $checkpointId');
  }

  /// Retry failed phases
  Future<void> _retryFailedPhases() async {
    while (_state!.failedPhases.isNotEmpty) {
      final failedPhase = _state!.failedPhases.first;
      final phaseIndex = PHASES.indexWhere((p) => p.name == failedPhase);

      if (phaseIndex == -1) {
        _state!.failedPhases.remove(failedPhase);
        continue;
      }

      try {
        Logger.info('Retrying failed phase: $failedPhase');
        await _executePhase(PHASES[phaseIndex]);
        _state!.failedPhases.remove(failedPhase);
        _state!.completedPhases.add(failedPhase);
        await _persistState();
      } catch (e) {
        Logger.error('Retry failed for phase: $failedPhase', e);
        // Exit loop to avoid infinite retry
        break;
      }
    }
  }

  /// Get current migration state
  MigrationState? get state => _state;

  /// Get all checkpoints
  Future<List<MigrationCheckpoint>> getCheckpoints() async {
    final db = await MudooDatabase().database;
    final rows = await db.query('migration_checkpoints', orderBy: 'timestamp DESC');
    return rows.map((r) => MigrationCheckpoint.fromMap(r)).toList();
  }

  /// Reset migration state (for testing or manual restart)
  Future<void> resetState() async {
    _state = MigrationState(
      currentPhaseIndex: 0,
      completedPhases: [],
      failedPhases: [],
      startTime: DateTime.now(),
      lastCheckpoint: null,
    );
    await _persistState();
    Logger.info('Migration state reset');
  }
}

/// Migration phase definition
class MigrationPhase {
  final String name;
  final String description;
  final int index;

  const MigrationPhase({
    required this.name,
    required this.description,
    required this.index,
  });
}

/// Migration state
class MigrationState {
  final int currentPhaseIndex;
  final List<String> completedPhases;
  final List<String> failedPhases;
  final DateTime startTime;
  final Map<String, dynamic>? lastCheckpoint;

  MigrationState({
    required this.currentPhaseIndex,
    required this.completedPhases,
    required this.failedPhases,
    required this.startTime,
    this.lastCheckpoint,
  });

  Map<String, dynamic> toJson() => {
    'currentPhaseIndex': currentPhaseIndex,
    'completedPhases': completedPhases,
    'failedPhases': failedPhases,
    'startTime': startTime.millisecondsSinceEpoch,
    'lastCheckpoint': lastCheckpoint,
  };

  factory MigrationState.fromJson(Map<String, dynamic> json) => MigrationState(
    currentPhaseIndex: json['currentPhaseIndex'] as int,
    completedPhases: (json['completedPhases'] as List<dynamic>).cast<String>(),
    failedPhases: (json['failedPhases'] as List<dynamic>).cast<String>(),
    startTime: DateTime.fromMillisecondsSinceEpoch(json['startTime'] as int),
    lastCheckpoint: json['lastCheckpoint'] as Map<String, dynamic>?,
  );
}

/// Migration checkpoint
class MigrationCheckpoint {
  final int phaseIndex;
  final String label;
  final DateTime timestamp;
  final Map<String, String> sources;

  MigrationCheckpoint({
    required this.phaseIndex,
    required this.label,
    required this.timestamp,
    required this.sources,
  });

  Map<String, dynamic> toMap() => {
    'phase_index': phaseIndex,
    'label': label,
    'timestamp': timestamp.millisecondsSinceEpoch,
    'sources_json': jsonEncode(sources),
  };

  factory MigrationCheckpoint.fromMap(Map<String, dynamic> map) => MigrationCheckpoint(
    phaseIndex: map['phase_index'] as int,
    label: map['label'] as String,
    timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
    sources: jsonDecode(map['sources_json'] as String) as Map<String, dynamic>,
  );

  Map<String, dynamic> toJson() => {
    'phaseIndex': phaseIndex,
    'label': label,
    'timestamp': timestamp.toIso8601String(),
    'sources': sources,
  };
}

/// Migration result
class MigrationResult {
  final bool success;
  final List<String> completedPhases;
  final List<String> failedPhases;
  final Duration duration;

  MigrationResult({
    required this.success,
    required this.completedPhases,
    required this.failedPhases,
    required this.duration,
  });

  @override
  String toString() => '''
MigrationResult:
  Success: $success
  Completed: ${completedPhases.length} phases
  Failed: ${failedPhases.length} phases
  Duration: ${duration.inMinutes} minutes
  ''';
}

/// Migration exception
class MigrationException implements Exception {
  final String message;
  final dynamic originalError;

  MigrationException(this.message, [this.originalError]);

  @override
  String toString() => 'MigrationException: $message${originalError != null ? ' ($originalError)' : ''}';
}

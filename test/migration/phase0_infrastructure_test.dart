// cspell:disable
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/core/services/backup_restore_service.dart';
import 'package:mudoo/core/services/migration_coordinator.dart';
import 'package:mudoo/core/services/migration_diagnostics.dart';

void main() {
  group('PHASE 0 Infrastructure Tests', () {
    late BackupRestoreService backupService;
    late MigrationCoordinator coordinator;
    late MigrationDiagnostics diagnostics;

    setUp(() async {
      // Initialize services
      backupService = BackupRestoreService();
      coordinator = MigrationCoordinator();
      diagnostics = MigrationDiagnostics();
      
      // Initialize SharedPreferences for testing
      SharedPreferences.setMockInitialValues({});
    });

    test('MudooDatabase initializes and creates migration_checkpoints table', () async {
      final db = await MudooDatabase().database;
      
      // Check if migration_checkpoints table exists
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='migration_checkpoints'"
      );
      
      expect(tables.isNotEmpty, true, reason: 'migration_checkpoints table should exist');
      
      // Check database version
      final version = await db.getVersion();
      expect(version, 6, reason: 'Database version should be 6');
      
      await db.close();
    });

    test('BackupRestoreService can be instantiated', () {
      expect(backupService, isNotNull);
    });

    test('MigrationCoordinator can be instantiated', () {
      expect(coordinator, isNotNull);
    });

    test('MigrationCoordinator has all 8 phases defined', () {
      expect(MigrationCoordinator.PHASES.length, 8);
      expect(MigrationCoordinator.PHASES[0].name, 'backup_pre_migration');
      expect(MigrationCoordinator.PHASES[7].name, 'cleanup_legacy');
    });

    test('MigrationDiagnostics can be instantiated', () {
      expect(diagnostics, isNotNull);
    });

    test('MigrationCoordinator state can be initialized', () async {
      await coordinator.initialize();
      
      final state = coordinator.state;
      expect(state, isNotNull);
      expect(state!.currentPhaseIndex, 0);
      expect(state.completedPhases.isEmpty, true);
      expect(state.failedPhases.isEmpty, true);
    });

    test('MigrationCoordinator can save and load state', () async {
      await coordinator.initialize();
      
      // Modify state
      await coordinator.resetState();
      
      // Load again
      await coordinator.initialize();
      
      final state = coordinator.state;
      expect(state!.currentPhaseIndex, 0);
    });

    test('MigrationCoordinator resetState works', () async {
      await coordinator.initialize();
      await coordinator.resetState();
      
      final state = coordinator.state;
      expect(state!.currentPhaseIndex, 0);
      expect(state.completedPhases.isEmpty, true);
    });

    test('BackupRestoreService can list backups', () async {
      final backups = await backupService.listBackups();
      expect(backups, isNotNull);
    });

    test('BackupRestoreService cleanupOldBackups is callable', () async {
      // This should not throw even if no backups exist
      await backupService.cleanupOldBackups(daysToKeep: 90);
    });

    test('Phase definitions are independent and ordered', () {
      final phases = MigrationCoordinator.PHASES;
      
      // Check that phases are in order
      for (int i = 0; i < phases.length; i++) {
        expect(phases[i].index, i);
      }
      
      // Check that all phases have unique names
      final names = phases.map((p) => p.name).toSet();
      expect(names.length, phases.length);
    });

    test('MigrationState can be serialized and deserialized', () {
      final state = MigrationState(
        currentPhaseIndex: 2,
        completedPhases: ['phase1', 'phase2'],
        failedPhases: ['phase3'],
        startTime: DateTime.now(),
        lastCheckpoint: {'test': 'data'},
      );
      
      final json = state.toJson();
      final restored = MigrationState.fromJson(json);
      
      expect(restored.currentPhaseIndex, state.currentPhaseIndex);
      expect(restored.completedPhases, state.completedPhases);
      expect(restored.failedPhases, state.failedPhases);
    });

    test('MigrationCheckpoint can be serialized and deserialized', () {
      final checkpoint = MigrationCheckpoint(
        phaseIndex: 1,
        label: 'test_checkpoint',
        timestamp: DateTime.now(),
        sources: {'db1': 'path1', 'db2': 'path2'},
      );
      
      final map = checkpoint.toMap();
      final restored = MigrationCheckpoint.fromMap(map);
      
      expect(restored.phaseIndex, checkpoint.phaseIndex);
      expect(restored.label, checkpoint.label);
      expect(restored.sources.length, checkpoint.sources.length);
    });

    test('MigrationResult can be created', () {
      final result = MigrationResult(
        success: true,
        completedPhases: ['phase1', 'phase2'],
        failedPhases: [],
        duration: const Duration(minutes: 5),
      );
      
      expect(result.success, true);
      expect(result.completedPhases.length, 2);
      expect(result.failedPhases.length, 0);
    });

    test('DatabaseAudit can be created', () {
      final audit = DatabaseAudit(
        dbName: 'test.db',
        path: '/path/to/test.db',
        version: 1,
        sizeBytes: 1024,
        tables: ['table1', 'table2'],
        tableCounts: {'table1': 10, 'table2': 20},
        exists: true,
      );
      
      expect(audit.dbName, 'test.db');
      expect(audit.formattedSize, '1.00 KB');
      expect(audit.tables.length, 2);
    });

    test('PreferencesAudit can be created', () {
      final audit = PreferencesAudit(
        totalKeys: 5,
        categorized: {
          'category1': ['key1', 'key2'],
          'category2': ['key3'],
        },
      );
      
      expect(audit.totalKeys, 5);
      expect(audit.categorized['category1']?.length, 2);
    });

    test('HiveAudit can be created', () {
      final audit = HiveAudit(
        boxes: ['box1', 'box2'],
        boxCounts: {'box1': 10, 'box2': 20},
      );
      
      expect(audit.boxes.length, 2);
      expect(audit.boxCounts['box1'], 10);
    });

    test('MigrationDiagnosticReport can be created', () {
      final report = MigrationDiagnosticReport(
        timestamp: DateTime.now(),
        databases: {},
        preferences: PreferencesAudit(totalKeys: 0, categorized: {}),
        hive: HiveAudit(boxes: [], boxCounts: {}),
        recommendations: ['test recommendation'],
      );
      
      expect(report.databases, isNotNull);
      expect(report.recommendations.length, 1);
    });

    test('ManualBackupResult can be created', () {
      final result = ManualBackupResult(
        success: true,
        backupCount: 3,
        backupPaths: ['/path/1', '/path/2', '/path/3'],
        errors: [],
        timestamp: DateTime.now(),
      );
      
      expect(result.success, true);
      expect(result.backupCount, 3);
      expect(result.errors.isEmpty, true);
    });
  });

  group('PHASE 0 Integration Tests', () {
    test('Full migration coordinator initialization flow', () async {
      final coordinator = MigrationCoordinator();
      
      // Initialize
      await coordinator.initialize();
      
      // Check state
      final state = coordinator.state;
      expect(state, isNotNull);
      expect(state!.currentPhaseIndex, 0);
      
      // Reset
      await coordinator.resetState();
      
      // Re-initialize
      await coordinator.initialize();
      expect(state!.currentPhaseIndex, 0);
    });

    test('Phase execution placeholders do not throw', () async {
      final coordinator = MigrationCoordinator();
      await coordinator.initialize();
      
      // Phase 0 (backup_pre_migration) will try to backup actual databases
      // This may fail in test environment, but should not crash
      try {
        await coordinator._executeBackupPreMigration();
      } catch (e) {
        // Expected in test environment - databases may not exist
        print('Phase 0 failed as expected in test: $e');
      }
      
      // Other phases are placeholders and should not throw
      await coordinator._executeCleanArchitectureCleanup();
      await coordinator._executeMigratePlayHistoryService();
      await coordinator._executeMigrateHiveDatabaseService();
      await coordinator._executeMigrateDatabaseServiceLegacy();
      await coordinator._executeMigrateSQLiteHelper();
      await coordinator._executeMigrateMediaIndex();
      await coordinator._executeVerifyIntegrity();
      await coordinator._executeCleanupLegacy();
    });
  });
}

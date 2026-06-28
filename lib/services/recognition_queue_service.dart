// cspell:disable
import 'dart:async';
import 'package:sqflite/sqflite.dart';
import '../core/logger.dart';
import '../models/audio_fingerprint.dart';
import 'database_service.dart';

/// ============================================================
/// RECOGNITION QUEUE SERVICE - Offline Queue Management
/// ============================================================
///
/// Responsibilities:
/// - Store fingerprints locally in SQLite
/// - Manage queue state (pending, processing, completed, failed)
/// - Provide CRUD operations for fingerprint records
/// - Filter and retrieve fingerprints by status
/// - Track retry attempts and failures
///
/// Architecture:
/// - Works offline-first: All data stored locally
/// - Integrates with DatabaseService for persistence
/// - RecognitionSyncService polls this queue for processing
///
class RecognitionQueueService {
  static final RecognitionQueueService _instance =
      RecognitionQueueService._internal();
  factory RecognitionQueueService() => _instance;
  RecognitionQueueService._internal();

  // ── Dependencies ─────────────────────────────────────────
  DatabaseService? _dbService;
  Database? _database;

  // ── State ─────────────────────────────────────────────────
  bool _isInitialized = false;

  // ── Stream Controllers ───────────────────────────────────
  final _queueUpdateController = StreamController<void>.broadcast();

  // ── Public Streams ───────────────────────────────────────
  /// Stream of queue updates (fired when any fingerprint changes)
  Stream<void> get queueUpdates => _queueUpdateController.stream;

  // ── Database Constants ──────────────────────────────────
  static const String _fingerprintsTable = 'audio_fingerprints';
  static const String _recognitionResultsTable = 'recognition_results';

  // ── Lifecycle ────────────────────────────────────────────

  /// Initialize the service and create tables if needed
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _dbService = DatabaseService();
      await _dbService!.initialize();
      _database = _dbService!.getDatabase();

      await _createTables();
      _isInitialized = true;
      Logger.info('RecognitionQueueService initialized');
    } catch (e, st) {
      Logger.error('Failed to initialize RecognitionQueueService', null, e, st);
    }
  }

  /// Dispose and cleanup
  Future<void> dispose() async {
    await _queueUpdateController.close();
    _isInitialized = false;
  }

  // ── Database Operations ──────────────────────────────────

  Future<void> _createTables() async {
    if (_database == null) return;

    try {
      // Fingerprints table
      await _database!.execute('''
        CREATE TABLE IF NOT EXISTS $_fingerprintsTable (
          id TEXT PRIMARY KEY,
          fingerprintData TEXT NOT NULL,
          sampleDuration REAL NOT NULL,
          capturedAt TEXT NOT NULL,
          status INTEGER NOT NULL DEFAULT 0,
          attemptCount INTEGER NOT NULL DEFAULT 0,
          lastAttemptAt TEXT,
          lastError TEXT,
          audioFilePath TEXT
        )
      ''');

      // Recognition results table
      await _database!.execute('''
        CREATE TABLE IF NOT EXISTS $_recognitionResultsTable (
          trackId TEXT PRIMARY KEY,
          fingerprintId TEXT NOT NULL,
          title TEXT NOT NULL,
          artist TEXT NOT NULL,
          album TEXT,
          albumArtUrl TEXT,
          albumArtPath TEXT,
          lyrics TEXT,
          year INTEGER,
          genre TEXT,
          confidence REAL NOT NULL,
          externalUrl TEXT,
          rawData TEXT,
          FOREIGN KEY (fingerprintId) REFERENCES $_fingerprintsTable(id)
        )
      ''');

      // Index for status queries
      await _database!.execute('''
        CREATE INDEX IF NOT EXISTS idx_fingerprints_status 
        ON $_fingerprintsTable(status)
      ''');

      Logger.info('Recognition queue tables created');
    } catch (e, st) {
      Logger.error('Failed to create recognition tables', null, e, st);
    }
  }

  // ── Queue Operations ─────────────────────────────────────

  /// Add a new fingerprint to the queue
  Future<bool> enqueueFingerprint(AudioFingerprint fingerprint) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return false;

    try {
      await _database!.insert(
        _fingerprintsTable,
        fingerprint.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      _queueUpdateController.add(null);
      Logger.info('Fingerprint enqueued: ${fingerprint.id}');
      return true;
    } catch (e, st) {
      Logger.error('Failed to enqueue fingerprint', null, e, st);
      return false;
    }
  }

  /// Get a fingerprint by ID
  Future<AudioFingerprint?> getFingerprint(String id) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return null;

    try {
      final maps = await _database!.query(
        _fingerprintsTable,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (maps.isEmpty) return null;
      return AudioFingerprint.fromMap(maps.first);
    } catch (e, st) {
      Logger.error('Failed to get fingerprint', null, e, st);
      return null;
    }
  }

  /// Get all fingerprints with a specific status
  Future<List<AudioFingerprint>> getFingerprintsByStatus(
    FingerprintStatus status, {
    int limit = 100,
  }) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final maps = await _database!.query(
        _fingerprintsTable,
        where: 'status = ?',
        whereArgs: [status.index],
        orderBy: 'capturedAt DESC',
        limit: limit,
      );

      return maps.map((m) => AudioFingerprint.fromMap(m)).toList();
    } catch (e, st) {
      Logger.error('Failed to get fingerprints by status', null, e, st);
      return [];
    }
  }

  /// Get pending fingerprints that need processing
  /// (status = pending OR failed with retry available)
  Future<List<AudioFingerprint>> getPendingFingerprints({
    int limit = 50,
  }) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final maps = await _database!.query(
        _fingerprintsTable,
        where: 'status = ? OR status = ?',
        whereArgs: [
          FingerprintStatus.pending.index,
          FingerprintStatus.failed.index,
        ],
        orderBy: 'capturedAt ASC',
        limit: limit,
      );

      return maps.map((m) => AudioFingerprint.fromMap(m)).toList();
    } catch (e, st) {
      Logger.error('Failed to get pending fingerprints', null, e, st);
      return [];
    }
  }

  /// Get all fingerprints
  Future<List<AudioFingerprint>> getAllFingerprints({int limit = 200}) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return [];

    try {
      final maps = await _database!.query(
        _fingerprintsTable,
        orderBy: 'capturedAt DESC',
        limit: limit,
      );

      return maps.map((m) => AudioFingerprint.fromMap(m)).toList();
    } catch (e, st) {
      Logger.error('Failed to get all fingerprints', null, e, st);
      return [];
    }
  }

  /// Update fingerprint status and result
  Future<bool> updateFingerprintStatus(
    String id, {
    required FingerprintStatus status,
    RecognitionResult? result,
    String? error,
  }) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return false;

    try {
      // Get current fingerprint to increment attempt count
      final current = await getFingerprint(id);
      final currentAttemptCount = current?.attemptCount ?? 0;

      final updates = <String, dynamic>{
        'status': status.index,
        'lastAttemptAt': DateTime.now().toIso8601String(),
      };

      if (error != null) {
        updates['lastError'] = error;
        updates['attemptCount'] = currentAttemptCount + 1;
      }

      await _database!.update(
        _fingerprintsTable,
        updates,
        where: 'id = ?',
        whereArgs: [id],
      );

      // Save result if provided
      if (result != null) {
        await _saveRecognitionResult(id, result);
      }

      _queueUpdateController.add(null);
      Logger.info('Fingerprint status updated: $id -> ${status.name}');
      return true;
    } catch (e, st) {
      Logger.error('Failed to update fingerprint status', null, e, st);
      return false;
    }
  }

  /// Delete a fingerprint and its result
  Future<bool> deleteFingerprint(String id) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return false;

    try {
      // Delete result first (foreign key constraint)
      await _database!.delete(
        _recognitionResultsTable,
        where: 'fingerprintId = ?',
        whereArgs: [id],
      );

      // Delete fingerprint
      await _database!.delete(
        _fingerprintsTable,
        where: 'id = ?',
        whereArgs: [id],
      );

      _queueUpdateController.add(null);
      Logger.info('Fingerprint deleted: $id');
      return true;
    } catch (e, st) {
      Logger.error('Failed to delete fingerprint', null, e, st);
      return false;
    }
  }

  /// Get queue statistics
  Future<Map<FingerprintStatus, int>> getQueueStats() async {
    if (!_isInitialized) await initialize();
    if (_database == null) {
      return {for (final s in FingerprintStatus.values) s: 0};
    }

    try {
      final stats = <FingerprintStatus, int>{};

      for (final status in FingerprintStatus.values) {
        final count = Sqflite.firstIntValue(
          await _database!.rawQuery(
            'SELECT COUNT(*) FROM $_fingerprintsTable WHERE status = ?',
            [status.index],
          ),
        );
        stats[status] = count ?? 0;
      }

      return stats;
    } catch (e, st) {
      Logger.error('Failed to get queue stats', null, e, st);
      return {for (final s in FingerprintStatus.values) s: 0};
    }
  }

  /// Get total pending count (for UI badges)
  Future<int> getPendingCount() async {
    if (!_isInitialized) await initialize();
    if (_database == null) return 0;

    try {
      final count = Sqflite.firstIntValue(
        await _database!.rawQuery(
          'SELECT COUNT(*) FROM $_fingerprintsTable WHERE status = ? OR status = ?',
          [FingerprintStatus.pending.index, FingerprintStatus.failed.index],
        ),
      );
      return count ?? 0;
    } catch (e, st) {
      Logger.error('Failed to get pending count', null, e, st);
      return 0;
    }
  }

  /// Get recognition result for a fingerprint
  Future<RecognitionResult?> getRecognitionResult(String fingerprintId) async {
    if (!_isInitialized) await initialize();
    if (_database == null) return null;

    try {
      final maps = await _database!.query(
        _recognitionResultsTable,
        where: 'fingerprintId = ?',
        whereArgs: [fingerprintId],
        limit: 1,
      );

      if (maps.isEmpty) return null;
      return RecognitionResult.fromMap(maps.first);
    } catch (e, st) {
      Logger.error('Failed to get recognition result', null, e, st);
      return null;
    }
  }

  // ── Private Helpers ─────────────────────────────────────

  Future<void> _saveRecognitionResult(
    String fingerprintId,
    RecognitionResult result,
  ) async {
    if (_database == null) return;

    final map = result.toMap();
    map['fingerprintId'] = fingerprintId;

    await _database!.insert(
      _recognitionResultsTable,
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}

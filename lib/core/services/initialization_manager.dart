import 'package:flutter/foundation.dart';
import '../../services/app_event_service.dart';
import '../../services/dashboard_service.dart';
import '../../services/database_service.dart';
import '../../services/hive_database_service.dart';
import '../../services/media_library_service.dart';
import '../../services/persistence_engine.dart';
import '../../services/unified_audio_service.dart';
import '../engines/duplicate_detector.dart';
import 'bluetooth_audio_service.dart';
import 'equalizer_service.dart';
import 'haptic_service.dart';
import 'notification_service.dart';
import 'permission_service.dart';
import 'play_history_service.dart';
import 'work_manager_service.dart';
import '../logger.dart';

/// Statut d'initialisation global
enum InitStatus { idle, inProgress, done, failed }

/// Étape d'initialisation avec statut
class InitStep {
  final String name;
  bool isDone;
  String? error;

  InitStep(this.name) : isDone = false;

  @override
  String toString() =>
      '$name: ${isDone ? "✅" : (error != null ? "❌ $error" : "⏳")}';
}

/// Gestionnaire d'initialisation séquentiel
/// Garantit que l'app ne crashe jamais au démarrage
class InitializationManager {
  static final InitializationManager _instance =
      InitializationManager._internal();
  factory InitializationManager() => _instance;
  InitializationManager._internal();

  InitStatus _status = InitStatus.idle;
  InitStatus get status => _status;
  bool get isInitialized => _status == InitStatus.done;

  final List<InitStep> steps = [];

  PermissionResult? _permissionResult;
  PermissionResult? get permissionResult => _permissionResult;

  bool _hasScanned = false;
  bool get hasScanned => _hasScanned;

  /// Run all initialization steps in order — never throws
  Future<void> initialize() async {
    if (_status == InitStatus.done || _status == InitStatus.inProgress) return;

    _status = InitStatus.inProgress;
    steps.clear();

    // 1. Haptic Service (SharedPreferences — très rapide)
    await _runStep('Retour haptique', () async {
      await HapticService().initialize();
    });

    // 2. Notifications
    await _runStep('Notifications', () async {
      await NotificationService().initialize();
    });

    // 3. Play History (SharedPreferences based — very fast)
    await _runStep('Historique écoute', () async {
      await PlayHistoryService().initialize();
    });

    // 4. Hive DB
    await _runStep('Hive Database', () async {
      await HiveDatabaseService().initialize();
    });

    // 5. SQLite — open failures are reported without deleting user data.
    await _runStep('SQLite Database', () async {
      await DatabaseService().initialize();
    });

    // 6. Permissions
    await _runStep('Permissions', () async {
      final current = await PermissionService().checkPermissions();
      if (!current.canScanMusic) {
        _permissionResult = await PermissionService().requestAllPermissions();
      } else {
        _permissionResult = current;
      }
    });

    // 7. Media Library (depends on permissions)
    await _runStep('Bibliothèque musicale', () async {
      await MediaLibraryService().initialize();
    });

    // 8. Égaliseur (avec persistence)
    await _runStep('Égaliseur', () async {
      await EqualizerService().load();
    });

    // 9. Bluetooth Audio
    await _runStep('Bluetooth Audio', () async {
      await BluetoothAudioService().initialize();
    });

    // 10. Unified Audio Service (must be initialized before UI)
    await _runStep('Service Audio', () async {
      await UnifiedAudioService.initialize();
    });

    // 10.5 Event bus + persistence + dashboard (needs UnifiedAudioService)
    await _runStep('Bus événements', () async {
      AppEventService.instance.initialize();
      PersistenceEngine.instance.initialize();
      await DashboardService().initialize();
    });

    // 11. WorkManager (tâches en arrière-plan)
    await _runStep('WorkManager', () async {
      await WorkManagerService().initialize();
      // Programmer les tâches périodiques
      await WorkManagerService().scheduleListeningStats();
      await WorkManagerService().schedulePlaylistSync();
      await WorkManagerService().scheduleCacheCleanup();
      await WorkManagerService().scheduleDailyReport();
    });

    _status = InitStatus.done;

    if (kDebugMode) {
      for (final step in steps) {
        Logger.info(step.toString());
      }
    }
  }

  Future<void> _runStep(String name, Future<void> Function() action) async {
    final step = InitStep(name);
    steps.add(step);
    try {
      await action();
      step.isDone = true;
    } catch (e, stack) {
      step.error = e.toString();
      Logger.error('InitStep "$name" failed: $e\n$stack');
      // Never rethrow — app must not crash
    }
  }

  /// Force une ré-initialisation complète (remet à zéro le statut)
  Future<void> reinitialize() async {
    _status = InitStatus.idle;
    _permissionResult = null;
    _hasScanned = false;
    steps.clear();
    await initialize();
  }

  /// Réinitialise uniquement le statut du scan (permet de relancer)
  void resetScanStatus() {
    _hasScanned = false;
  }

  /// Run music scan + duplicate detection after permissions granted
  Future<int> runMusicScan() async {
    if (!(_permissionResult?.canScanMusic ?? false)) {
      Logger.info('Scan skipped — no audio permission');
      return 0;
    }

    try {
      final notif = NotificationService();
      await notif.showScanProgress(0, message: 'Démarrage du scan...');

      final library = MediaLibraryService();
      if (!library.isInitialized) {
        await library.initialize();
      }
      final tracks = await library.getAllSongs();

      // Show completion notification
      final count = tracks.length;
      await notif.showScanCompleted(count);
      _hasScanned = true;

      // Detect duplicates if we have tracks
      if (count > 1) {
        final detector = DuplicateDetector();
        final groups = await detector.detectDuplicates(tracks);
        final dupCount = detector.countDuplicateTracks(groups);
        if (dupCount > 0) {
          await notif.showDuplicatesDetected(dupCount);
        }
      }

      return count;
    } catch (e) {
      Logger.error('runMusicScan error: $e');
      return 0;
    }
  }

  /// Full diagnostic report for debug
  String get diagnosticReport {
    final sb = StringBuffer()
      ..writeln('=== Mudoo Initialization Report ===')
      ..writeln('Status: $_status')
      ..writeln('Steps:');
    for (final s in steps) {
      sb.writeln('  $s');
    }
    sb
      ..writeln()
      ..writeln('Permissions:')
      ..writeln('  audio: ${_permissionResult?.audioGranted}')
      ..writeln('  storage: ${_permissionResult?.storageGranted}')
      ..writeln('  notifications: ${_permissionResult?.notificationGranted}')
      ..writeln('Scan done: $_hasScanned')
      ..writeln('===================================');
    return sb.toString();
  }
}

import 'package:flutter/foundation.dart';
import '../../services/database_service.dart';
import '../../services/hive_database_service.dart';
import '../../services/media_library_service.dart';
import '../../services/unified_audio_service.dart';
import '../../services/app_event_service.dart';
import '../../services/user_profile_service.dart';
import '../../services/user_settings_service.dart';
import '../../services/persistence_engine.dart';
import '../../services/language_correction_service.dart';
import '../engines/duplicate_detector.dart';
import 'bluetooth_audio_service.dart';
import 'equalizer_service.dart';
import 'haptic_service.dart';
import 'notification_service.dart';
import 'permission_service.dart';
import 'play_history_service.dart';
import 'widget_settings_service.dart';
import 'work_manager_service.dart';
import '../../services/home_widget_service.dart';
import '../../services/dashboard_service.dart';
import '../../services/achievement_service.dart';
import '../../services/sleep_timer_service.dart';
import '../../features/enrichment/cover_art_fetch_service.dart';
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

    // 5. SQLite — crash-safe (auto-recovery built in)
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
      // Wire notification action buttons → audio engine (background-safe)
      NotificationService().actionCallback = (actionId) {
        if (!UnifiedAudioService.isInitialized) return;
        switch (actionId) {
          case 'action_prev':
            UnifiedAudioService.instance.previous();
          case 'action_play_pause':
            UnifiedAudioService.instance.playPause();
          case 'action_next':
            UnifiedAudioService.instance.next();
        }
      };
    });

    // 10.5 App Event Service (bridges audio + data → EventBus)
    await _runStep('Event Service', () async {
      AppEventService.instance.initialize();
    });

    // 10.6 User Settings (load persisted settings before UI)
    await _runStep('User Settings', () async {
      await UserSettingsService.instance.initialize();
    });

    // 10.7 User Profile (load persisted profile)
    await _runStep('User Profile', () async {
      await UserProfileService.instance.initialize();
    });

    // 10.8 Persistence Engine (event-driven auto-save coordinator)
    await _runStep('Persistence Engine', () async {
      PersistenceEngine.instance.initialize();
    });

    // 10.9 Language Correction Service (metadata-based AI language classifier)
    await _runStep('Language Correction', () async {
      await LanguageCorrectionService.instance.initialize();
    });

    // 11. Widget Settings
    await _runStep('Widget Settings', () async {
      await WidgetSettingsService.initialize();
    });

    // 11.5 Home Screen Widget (Android AppWidget bridge)
    await _runStep('Home Widget', () async {
      await HomeWidgetService().initialize();
    });

    // 11.6 Dashboard Service (listening time, streak, sessions)
    await _runStep('Dashboard Stats', () async {
      await DashboardService().initialize();
    });

    // 11.7 Achievement Service (evaluate + persist)
    await _runStep('Achievements', () async {
      await AchievementService().initialize();
    });

    // 11.8 Sleep Timer Service (resume persisted timer on restart)
    await _runStep('Sleep Timer', () async {
      await SleepTimerService().initialize();
    });

    // 11.9 Cover Art Fetch Service (auto-fetch artwork when online)
    await _runStep('Cover Art Service', () async {
      await CoverArtFetchService().initialize();
    });

    // 12. WorkManager (tâches en arrière-plan)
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

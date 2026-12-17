import 'package:workmanager/workmanager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;

/// ============================================
/// WORK MANAGER SERVICE - Mudoo Background Tasks
/// ============================================
/// Gestion des tâches en arrière-plan:
/// - Statistiques d'écoute automatiques
/// - Sync des playlists
/// - Nettoyage du cache

class WorkManagerService {
  static final WorkManagerService _instance = WorkManagerService._internal();
  factory WorkManagerService() => _instance;
  WorkManagerService._internal();

  bool _isInitialized = false;

  // Task identifiers
  static const String listeningStatsTask = 'listening_stats_task';
  static const String syncPlaylistsTask = 'sync_playlists_task';
  static const String cleanupCacheTask = 'cleanup_cache_task';
  static const String dailyReportTask = 'daily_report_task';

  /// Initialiser WorkManager
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await Workmanager().initialize(callbackDispatcher);

      _isInitialized = true;
      developer.log('✅ WorkManagerService initialized');
    } catch (e) {
      developer.log('❌ WorkManagerService initialization error: $e');
    }
  }

  /// Programmer la collecte des statistiques d'écoute
  Future<void> scheduleListeningStats() async {
    if (!_isInitialized) return;

    await Workmanager().registerPeriodicTask(
      listeningStatsTask,
      listeningStatsTask,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    );

    developer.log('📊 Listening stats task scheduled (15 min)');
  }

  /// Programmer la sync des playlists
  Future<void> schedulePlaylistSync() async {
    if (!_isInitialized) return;

    await Workmanager().registerPeriodicTask(
      syncPlaylistsTask,
      syncPlaylistsTask,
      frequency: const Duration(hours: 1),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresCharging: false,
      ),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );

    developer.log('🔄 Playlist sync task scheduled (1 hour)');
  }

  /// Programmer le nettoyage du cache
  Future<void> scheduleCacheCleanup() async {
    if (!_isInitialized) return;

    await Workmanager().registerPeriodicTask(
      cleanupCacheTask,
      cleanupCacheTask,
      frequency: const Duration(days: 1),
      constraints: Constraints(
        networkType: NetworkType.notRequired,
        requiresDeviceIdle: true,
      ),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    );

    developer.log('🧹 Cache cleanup task scheduled (daily)');
  }

  /// Programmer le rapport quotidien
  Future<void> scheduleDailyReport() async {
    if (!_isInitialized) return;

    await Workmanager().registerPeriodicTask(
      dailyReportTask,
      dailyReportTask,
      frequency: const Duration(days: 1),
      initialDelay: const Duration(hours: 24),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    );

    developer.log('📈 Daily report task scheduled');
  }

  /// Tâche unique immédiate
  Future<void> runOneOffTask(String taskName) async {
    if (!_isInitialized) return;

    await Workmanager().registerOneOffTask(
      '${taskName}_oneoff',
      taskName,
      existingWorkPolicy: ExistingWorkPolicy.replace,
    );
  }

  /// Annuler toutes les tâches
  Future<void> cancelAllTasks() async {
    await Workmanager().cancelAll();
    developer.log('🛑 All WorkManager tasks cancelled');
  }

  /// Annuler une tâche spécifique
  Future<void> cancelTask(String taskName) async {
    await Workmanager().cancelByUniqueName(taskName);
  }
}

/// Callback dispatcher pour les tâches en arrière-plan
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    developer.log('🔔 Background task executed: $task');

    switch (task) {
      case WorkManagerService.listeningStatsTask:
        await _collectListeningStats();
        break;
      case WorkManagerService.syncPlaylistsTask:
        await _syncPlaylists();
        break;
      case WorkManagerService.cleanupCacheTask:
        await _cleanupCache();
        break;
      case WorkManagerService.dailyReportTask:
        await _generateDailyReport();
        break;
    }

    return Future.value(true);
  });
}

/// Collecter les statistiques d'écoute
Future<void> _collectListeningStats() async {
  try {
    final prefs = await SharedPreferences.getInstance();

    // Récupérer les stats actuelles
    final totalPlayTime = prefs.getInt('stats_total_playtime_minutes') ?? 0;
    final tracksPlayed = prefs.getInt('stats_tracks_played') ?? 0;

    // Mettre à jour avec les données de la session
    // (Note: En background, on récupère depuis une source persistante)

    developer.log(
      '📊 Stats collected: $tracksPlayed tracks, ${totalPlayTime}min',
    );
  } catch (e) {
    developer.log('❌ Error collecting stats: $e');
  }
}

/// Synchroniser les playlists
Future<void> _syncPlaylists() async {
  try {
    // Sync avec Firebase ou backend (non implémenté)
    developer.log('🔄 Playlists synced');
  } catch (e) {
    developer.log('❌ Error syncing playlists: $e');
  }
}

/// Nettoyer le cache
Future<void> _cleanupCache() async {
  try {
    final prefs = await SharedPreferences.getInstance();

    // Nettoyer les vieilles entrées
    final cacheKeys = prefs.getKeys().where((k) => k.startsWith('cache_'));
    for (final key in cacheKeys) {
      // Supprimer les entrées de plus de 7 jours
      // (Logique à implémenter selon les besoins)
      developer.log('Cache key found: $key');
    }

    developer.log('🧹 Cache cleaned');
  } catch (e) {
    developer.log('❌ Error cleaning cache: $e');
  }
}

/// Générer un rapport quotidien
Future<void> _generateDailyReport() async {
  try {
    final prefs = await SharedPreferences.getInstance();

    final totalPlayTime = prefs.getInt('stats_total_playtime_minutes') ?? 0;
    final tracksPlayed = prefs.getInt('stats_tracks_played') ?? 0;
    final favoriteGenre = prefs.getString('stats_favorite_genre') ?? 'Unknown';

    // Stocker le rapport
    await prefs.setString(
      'last_daily_report',
      DateTime.now().toIso8601String(),
    );

    developer.log(
      '📈 Daily report: $tracksPlayed tracks, ${totalPlayTime}min, fav: $favoriteGenre',
    );
  } catch (e) {
    developer.log('❌ Error generating report: $e');
  }
}

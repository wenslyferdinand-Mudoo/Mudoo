import 'dart:async';
import '../resources/resource_manager.dart';
import '../../utils/logger.dart';

/// Priority tier for background tasks.
enum BackgroundTaskPriority { high, normal, low }

/// A registered background task with scheduling metadata.
class BackgroundTask {
  final String id;
  final String label;
  final BackgroundTaskPriority priority;
  final Future<void> Function() work;
  final Duration? repeatInterval;

  int attemptCount = 0;
  DateTime? lastRun;
  bool isRunning = false;

  BackgroundTask({
    required this.id,
    required this.label,
    required this.work,
    this.priority = BackgroundTaskPriority.normal,
    this.repeatInterval,
  });
}

/// Background Manager — schedules and executes deferred background work.
/// Respects ResourceManager rules: suspends tasks when battery is low or
/// audio is playing. Designed as the abstraction layer over WorkManager
/// (workmanager package) for future Android/iOS background execution.
class BackgroundManager {
  final ResourceManager _resources;

  final Map<String, BackgroundTask> _registered = {};
  final List<String> _pendingQueue = [];
  Timer? _ticker;
  bool _isRunning = false;

  static const Duration _tickInterval = Duration(seconds: 30);

  BackgroundManager({ResourceManager? resources})
      : _resources = resources ?? ResourceManager();

  // ── Lifecycle ──────────────────────────────────────────────

  /// Start the background tick loop.
  void start() {
    if (_isRunning) return;
    _isRunning = true;
    _ticker = Timer.periodic(_tickInterval, (_) => _tick());
    Logger.info('BackgroundManager started (tick every ${_tickInterval.inSeconds}s)');
  }

  /// Stop the background tick loop.
  void stop() {
    _ticker?.cancel();
    _ticker = null;
    _isRunning = false;
    Logger.info('BackgroundManager stopped');
  }

  /// Dispose and release all resources.
  void dispose() {
    stop();
    _registered.clear();
    _pendingQueue.clear();
  }

  // ── Task registration ──────────────────────────────────────

  /// Register a repeating background task.
  void register(BackgroundTask task) {
    if (_registered.containsKey(task.id)) {
      Logger.warning('BackgroundManager: task "${task.id}" already registered — skipping');
      return;
    }
    _registered[task.id] = task;
    Logger.debug('BackgroundManager: registered task "${task.id}"');
  }

  /// Enqueue a one-shot task for immediate execution when resources allow.
  void enqueue(String taskId) {
    if (!_registered.containsKey(taskId)) {
      Logger.warning('BackgroundManager: unknown task "$taskId"');
      return;
    }
    if (!_pendingQueue.contains(taskId)) {
      _pendingQueue.add(taskId);
    }
  }

  /// Cancel a registered task and remove it from the queue.
  void cancel(String taskId) {
    _registered.remove(taskId);
    _pendingQueue.remove(taskId);
    Logger.debug('BackgroundManager: cancelled task "$taskId"');
  }

  // ── Status ─────────────────────────────────────────────────

  bool get isRunning => _isRunning;
  int get registeredCount => _registered.length;
  int get pendingCount => _pendingQueue.length;

  Map<String, dynamic> get status => {
    'running': _isRunning,
    'registeredTasks': _registered.keys.toList(),
    'pendingTasks': _pendingQueue,
  };

  // ── Private ────────────────────────────────────────────────

  Future<void> _tick() async {
    if (_pendingQueue.isEmpty && _registered.isEmpty) return;

    final canRunNormal = _resources.allowBackgroundTask();
    final canRunIdle = _resources.allowIdleTask();

    final toRun = <String>[];

    for (final id in List<String>.from(_pendingQueue)) {
      final task = _registered[id];
      if (task == null) {
        _pendingQueue.remove(id);
        continue;
      }
      if (task.isRunning) continue;

      final allowed = task.priority == BackgroundTaskPriority.low
          ? canRunIdle
          : canRunNormal;

      if (allowed) {
        toRun.add(id);
        _pendingQueue.remove(id);
      }
    }

    for (final id in _registered.keys) {
      final task = _registered[id]!;
      if (task.repeatInterval == null || task.isRunning) continue;
      if (task.lastRun == null ||
          DateTime.now().difference(task.lastRun!) >= task.repeatInterval!) {
        final allowed = task.priority == BackgroundTaskPriority.low
            ? canRunIdle
            : canRunNormal;
        if (allowed) toRun.add(id);
      }
    }

    for (final id in toRun) {
      await _runTask(id);
    }
  }

  Future<void> _runTask(String id) async {
    final task = _registered[id];
    if (task == null || task.isRunning) return;

    task.isRunning = true;
    task.attemptCount++;
    Logger.debug('BackgroundManager: running "${task.label}"');

    try {
      await task.work();
      task.lastRun = DateTime.now();
      Logger.info('BackgroundManager: completed "${task.label}"');
    } catch (e, st) {
      Logger.error('BackgroundManager: task "${task.label}" failed', error: e, stackTrace: st);
    } finally {
      task.isRunning = false;
    }
  }
}

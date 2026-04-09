import '../events/event_bus.dart';
import '../events/event.dart';
import '../scheduler/workflow_scheduler.dart';
import '../registry/workflow_registry.dart';
import '../../utils/logger.dart';

/// Core orchestrator - the heart of Mudoo's event-driven architecture.
/// Routes events to registered workflows via the scheduler.
class MudooOrchestrator {
  final EventBus eventBus;
  final WorkflowScheduler scheduler;
  final WorkflowRegistry registry;
  bool _isRunning = false;
  bool _isDisposed = false;
  bool _networkHeavyTasksDisabled = false;
  bool _localProcessingModeEnabled = false;
  bool _heavyAnalysisBlocked = false;

  MudooOrchestrator({
    required this.eventBus,
    required this.scheduler,
    required this.registry,
  });

  /// Start the orchestrator and begin listening for events.
  void start() {
    if (_isRunning || _isDisposed) return;

    _isRunning = true;
    Logger.info('MudooOrchestrator started');

    eventBus.stream.listen(
      (event) {
        if (!_isRunning) return;

        try {
          final workflows = registry.getWorkflows(event.type);
          if (workflows.isEmpty) {
            Logger.debug('No workflows registered for event: ${event.type}');
            return;
          }

          Logger.workflow(
            event.type,
            'Processing ${workflows.length} workflows',
          );

          for (final workflow in workflows) {
            try {
              scheduler.schedule(workflow, event);
            } catch (e, stackTrace) {
              Logger.error(
                'Failed to schedule workflow: ${workflow.name}',
                error: e,
                stackTrace: stackTrace,
              );
            }
          }
        } catch (e, stackTrace) {
          Logger.error(
            'Error processing event: ${event.type}',
            error: e,
            stackTrace: stackTrace,
          );
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        Logger.error(
          'Event bus stream error',
          error: error,
          stackTrace: stackTrace,
        );
      },
      onDone: () {
        Logger.info('Event bus stream closed');
        _isRunning = false;
      },
    );
  }

  /// Stop the orchestrator.
  void stop() {
    if (!_isRunning) return;
    _isRunning = false;
    Logger.info('MudooOrchestrator stopped');
  }

  /// Dispose the orchestrator and release resources.
  void dispose() {
    if (_isDisposed) return;
    stop();
    _isDisposed = true;
    eventBus.dispose();
    Logger.info('MudooOrchestrator disposed');
  }

  /// Check if orchestrator is currently running.
  bool get isRunning => _isRunning;

  /// Check if orchestrator has been disposed.
  bool get isDisposed => _isDisposed;

  /// Emit an event directly through the orchestrator's event bus.
  void emit(MudooEvent event) {
    if (_isDisposed) {
      throw StateError(
        'Cannot emit event: MudooOrchestrator has been disposed',
      );
    }
    if (!_isRunning) {
      Logger.warning(
        'Emitting event while orchestrator is not running: ${event.type}',
      );
    }
    eventBus.emit(event);
  }

  /// Get count of registered workflows for an event type.
  int getWorkflowCount(String eventType) {
    return registry.getWorkflows(eventType).length;
  }

  /// Get list of all registered event types.
  List<String> get registeredEventTypes => registry.registeredEvents;

  // ── Specification policy enforcement ──────────────────────

  /// Disable execution of workflows that require network (offline-first policy).
  void disableNetworkHeavyTasks() {
    _networkHeavyTasksDisabled = true;
    Logger.info(
      'MudooOrchestrator: network-heavy tasks disabled (offline-first)',
    );
  }

  /// Enable local-processing-only mode (privacy-first policy).
  void enableLocalProcessingMode() {
    _localProcessingModeEnabled = true;
    Logger.info(
      'MudooOrchestrator: local processing mode enabled (privacy-first)',
    );
  }

  /// Reduce background workflow load (RAM or battery pressure).
  void reduceBackgroundWorkflows() {
    scheduler.pauseLowPriority();
    Logger.warning(
      'MudooOrchestrator: background workflows reduced (resource pressure)',
    );
  }

  /// Block heavy analysis workflows (audio playing).
  void blockHeavyAnalysis() {
    _heavyAnalysisBlocked = true;
    Logger.info('MudooOrchestrator: heavy analysis blocked (playback active)');
  }

  /// Unblock heavy analysis when playback stops.
  void unblockHeavyAnalysis() {
    _heavyAnalysisBlocked = false;
    Logger.info('MudooOrchestrator: heavy analysis unblocked');
  }

  bool get networkHeavyTasksDisabled => _networkHeavyTasksDisabled;
  bool get localProcessingModeEnabled => _localProcessingModeEnabled;
  bool get heavyAnalysisBlocked => _heavyAnalysisBlocked;
}

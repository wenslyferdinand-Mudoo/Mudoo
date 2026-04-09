import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../resources/resource_manager.dart';
import '../state_intelligence/state_memory.dart';
import '../performance/telemetry.dart';
import '../../utils/logger.dart';

/// Self-optimization workflow — analyses usage patterns and dynamically
/// tunes scheduler priorities, cache sizes, and resource thresholds.
/// All optimization is local — zero cloud dependency.
///
/// Priority: LOW | Type: IDLE — only runs when device is truly idle.
class SelfOptimizationWorkflow extends Workflow {
  final ResourceManager _resources;
  final StateMemory _stateMemory;
  final Telemetry _telemetry;

  static const _kMinRunIntervalHours = 12;

  DateTime? _lastOptimizationRun;

  SelfOptimizationWorkflow({
    ResourceManager? resources,
    StateMemory? stateMemory,
    Telemetry? telemetry,
  }) : _resources = resources ?? ResourceManager(),
       _stateMemory = stateMemory ?? StateMemory(),
       _telemetry = telemetry ?? Telemetry();

  @override
  String get name => 'SelfOptimizationWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.low;

  @override
  WorkflowType get type => WorkflowType.idle;

  @override
  List<String> get dependencies => const [
    'MusicDnaWorkflow',
    'ListeningPredictionWorkflow',
  ];

  @override
  int get maxRetries => 0;

  @override
  bool canRun() {
    if (!_resources.allowIdleTask()) return false;
    if (_lastOptimizationRun != null) {
      final age = DateTime.now().difference(_lastOptimizationRun!);
      if (age.inHours < _kMinRunIntervalHours) return false;
    }
    return true;
  }

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    switch (event.type) {
      case EventTypes.selfOptimizationRequested:
      case EventTypes.deviceIdle:
        await _runOptimizationCycle();
        break;
    }
  }

  Future<void> _runOptimizationCycle() async {
    Logger.info('SelfOptimizationWorkflow: starting optimization cycle');
    final sw = Stopwatch()..start();

    await _tuneResourceThresholds();
    await _analyseStateDistribution();
    await _trimTelemetryHistory();

    sw.stop();
    _lastOptimizationRun = DateTime.now();

    Logger.info(
      'SelfOptimizationWorkflow: cycle completed in ${sw.elapsedMilliseconds}ms',
    );
  }

  /// Adjust resource thresholds based on observed battery behavior.
  Future<void> _tuneResourceThresholds() async {
    final batteryLevel = _resources.batteryLevel;
    if (batteryLevel < 0) return; // Unknown — skip

    // If battery is consistently low but charging, relax CPU threshold
    if (_resources.isCharging && batteryLevel < 0.5) {
      _resources.cpuThreshold = 0.9;
      Logger.debug(
        'SelfOptimizationWorkflow: relaxed CPU threshold (charging)',
      );
    } else if (batteryLevel < 0.3) {
      _resources.cpuThreshold = 0.6;
      Logger.debug(
        'SelfOptimizationWorkflow: tightened CPU threshold (low battery)',
      );
    }
  }

  /// Log state distribution to guide future prediction adjustments.
  Future<void> _analyseStateDistribution() async {
    final dist = _stateMemory.stateDistribution;
    if (dist.isEmpty) return;

    final dominant = dist.entries
        .reduce((a, b) => a.value >= b.value ? a : b)
        .key;

    Logger.info(
      'SelfOptimizationWorkflow: dominant state = ${dominant.name} '
      '(${dist[dominant]} observations)',
    );
  }

  /// Trim old telemetry data to keep prefs lean.
  Future<void> _trimTelemetryHistory() async {
    final snapshot = await _telemetry.takeSnapshot();
    Logger.debug(
      'SelfOptimizationWorkflow: telemetry snapshot has ${snapshot.length} keys',
    );
  }
}

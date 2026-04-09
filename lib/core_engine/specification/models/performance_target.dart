/// A measurable performance target for Mudoo.
class PerformanceTarget {
  final String metric;
  final double targetValue;
  final String unit;
  final bool lowerIsBetter;

  const PerformanceTarget(
    this.metric,
    this.targetValue, {
    this.unit = '',
    this.lowerIsBetter = true,
  });

  /// Check whether [measuredValue] satisfies this target.
  bool isMet(double measuredValue) {
    return lowerIsBetter
        ? measuredValue <= targetValue
        : measuredValue >= targetValue;
  }

  @override
  String toString() =>
      '$metric ${lowerIsBetter ? "<" : ">"} $targetValue${unit.isNotEmpty ? " $unit" : ""}';
}

/// Mudoo's official performance targets — source of truth.
class MudooPerformanceTargets {
  static const startupTimeMs = PerformanceTarget(
    'startup_time',
    2000,
    unit: 'ms',
  );
  static const playbackLatencyMs = PerformanceTarget(
    'playback_latency',
    100,
    unit: 'ms',
  );
  static const ramUsageMb = PerformanceTarget(
    'ram_usage',
    200,
    unit: 'MB',
  );
  static const scanTimeMs = PerformanceTarget(
    'scan_time',
    60000,
    unit: 'ms',
  );
  static const batterySuspendThreshold = PerformanceTarget(
    'battery_suspend_threshold',
    0.20,
    unit: '',
    lowerIsBetter: false, // battery level must be ABOVE this
  );

  static const all = [
    startupTimeMs,
    playbackLatencyMs,
    ramUsageMb,
    scanTimeMs,
    batterySuspendThreshold,
  ];
}

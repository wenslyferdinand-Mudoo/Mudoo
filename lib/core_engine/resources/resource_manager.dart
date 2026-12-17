/// Battery threshold below which LOW priority workflows are suspended.
const double _kBatteryLowThreshold = 0.25;

/// Battery threshold below which even MEDIUM priority workflows are deferred.
const double _kBatteryCriticalThreshold = 0.10;

/// Resource manager - monitors device resources for workflow optimization.
/// Drives dynamic scheduling rules: battery, audio state, device idle.
class ResourceManager {
  bool _lowPowerMode = false;
  double _cpuLoadThreshold = 0.8;

  /// Battery level 0.0–1.0. -1.0 means unknown.
  double _batteryLevel = -1.0;

  /// Whether audio playback is currently active.
  bool _audioPlaying = false;

  /// Current RAM usage in MB (0 = unknown).
  double _currentRamMb = 0.0;

  /// Whether the device is considered idle (screen off / no interaction).
  bool _deviceIdle = false;

  /// Whether the device is currently charging.
  bool _isCharging = false;

  // ── Setters ───────────────────────────────────────────────

  /// Set low power mode status (system-reported).
  // ignore: use_setters_to_change_properties
  void setLowPowerMode(bool enabled) => _lowPowerMode = enabled;

  /// Update battery level (0.0–1.0). Call from battery plugin or sensor.
  void setBatteryLevel(double level) {
    _batteryLevel = level.clamp(0.0, 1.0);
    if (_batteryLevel <= _kBatteryCriticalThreshold) {
      _lowPowerMode = true;
    }
  }

  /// Notify the resource manager that audio playback started or stopped.
  set audioPlaying(bool playing) => _audioPlaying = playing;

  /// Notify the resource manager that device idle state changed.
  set deviceIdle(bool idle) => _deviceIdle = idle;

  /// Notify the resource manager of charging state.
  void setCharging(bool charging) {
    _isCharging = charging;
    if (charging) _lowPowerMode = false;
  }

  /// Configure CPU load threshold for heavy task allowance.
  set cpuThreshold(double threshold) {
    _cpuLoadThreshold = threshold.clamp(0.0, 1.0);
  }

  // ── Resource Rules ────────────────────────────────────────

  /// Allow HEAVY (HIGH priority, REALTIME) tasks.
  /// Blocked only when battery is critical or low-power mode is forced.
  bool allowHeavyTask() {
    if (_lowPowerMode) {
      return false;
    }
    if (_batteryLevel >= 0 && _batteryLevel <= _kBatteryCriticalThreshold) {
      return false;
    }
    return true;
  }

  /// Allow BACKGROUND tasks (MEDIUM priority).
  /// Blocked when battery is low AND audio is playing (double pressure).
  bool allowBackgroundTask() {
    if (!allowHeavyTask()) {
      return false;
    }
    if (_batteryLevel >= 0 &&
        _batteryLevel <= _kBatteryLowThreshold &&
        _audioPlaying) {
      return false;
    }
    return true;
  }

  /// Allow IDLE tasks — only when device is truly idle, battery OK.
  /// IF battery < 25% → suspend LOW priority workflows.
  /// IF audio_playing → block heavy analysis.
  /// IF device_idle → allow AI optimization.
  bool allowIdleTask() {
    if (_batteryLevel >= 0 && _batteryLevel <= _kBatteryLowThreshold) {
      return false;
    }
    if (_audioPlaying) {
      return false;
    }
    return _deviceIdle;
  }

  /// Allow lightweight tasks — always allowed unless battery is critical.
  bool allowLightTask() {
    return _batteryLevel < 0 || _batteryLevel > _kBatteryCriticalThreshold;
  }

  // ── Convenience checks ────────────────────────────────────

  bool get isBatteryLow =>
      _batteryLevel >= 0 && _batteryLevel <= _kBatteryLowThreshold;

  bool get isBatteryCritical =>
      _batteryLevel >= 0 && _batteryLevel <= _kBatteryCriticalThreshold;

  bool get isAudioPlaying => _audioPlaying;
  bool get isDeviceIdle => _deviceIdle;
  bool get isCharging => _isCharging;
  double get batteryLevel => _batteryLevel;

  /// Current RAM usage in MB. Updated via [setRamUsage].
  double get currentRamMb => _currentRamMb;

  /// Update the current RAM usage metric.
  void setRamUsage(double mb) => _currentRamMb = mb.clamp(0.0, double.infinity);

  // ── Status ────────────────────────────────────────────────

  /// Full resource status snapshot for health monitoring.
  Map<String, dynamic> get status => {
    'lowPowerMode': _lowPowerMode,
    'cpuThreshold': _cpuLoadThreshold,
    'batteryLevel': _batteryLevel,
    'batteryLow': isBatteryLow,
    'batteryCritical': isBatteryCritical,
    'audioPlaying': _audioPlaying,
    'deviceIdle': _deviceIdle,
    'isCharging': _isCharging,
    'allowHeavyTasks': allowHeavyTask(),
    'allowBackgroundTasks': allowBackgroundTask(),
    'allowIdleTasks': allowIdleTask(),
    'allowLightTasks': allowLightTask(),
  };
}
